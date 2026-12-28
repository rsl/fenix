# One long-lived relay per box: read the box websocket's executed events
# into output rows + the storage mirror, then re-broadcast the run so its
# surfaces reload from the record. ComfyUI broadcasts execution events to
# every connected client, so attribution is by prompt_id alone. Hosted as
# a boot thread in the jobs process (reloading off) — it lives and dies
# with that process, so there is no orphaned-job state to guard against;
# a GoodJob forever-job fought the lifecycle instead of riding it. Belt
# and braces holds: the run's own job confirms completion via /history,
# so a dead listener never strands a finished run — it only costs the
# mirror and the early output signal.
require 'json'
require 'websocket-client-simple'
require 'base64'

module Comfy
  # A module with class methods only — the relay holds no state; the box
  # identity is the CLIENT_ID constant.
  # rubocop:disable-next Metrics/ModuleLength -- one relay module by contract
  module BoxListener
    RECONNECT_DELAY = 3
    # A socket that dies without a close frame leaves the gem's reader
    # blocked in getc forever — the :close event never fires. Silence
    # alone cannot tell a half-open socket from a box mid model-load, so
    # the watchdog pings after this long: a healthy box answers pong (any
    # frame refreshes the clock), a dead socket stays silent through the
    # grace and reconnects.
    STALE_GAP = 15
    PING_GRACE = 5
    # How often the hold loop re-reads the rendering run from the record —
    # idle loops must not query Postgres twice a second forever.
    RENDER_POLL_INTERVAL = 5
    # Preview frames ride one per half-second: Solid Cable polls Postgres,
    # so every broadcast is a row; the gap keeps the stream live without
    # flooding it.
    PREVIEW_GAP = 0.5
    # The relay's identity on the box. ComfyUI sends execution events only
    # to the submitting client — status alone broadcasts to all — so the
    # run's job must submit under THIS id for the relay to see anything.
    # One render at a time (the gate), so one identity serves the box.
    CLIENT_ID = 'fenix'

    # The jobs process boots with reloading off, so to_prepare runs once
    # — one daemon thread per process, by construction.
    def self.start
      Rails.logger.info '[box-listener] starting relay thread'
      Thread.new do
        Thread.current.name = 'comfy-box-listener'
        loop do
          relay_until_closed
          sleep RECONNECT_DELAY
        end
      end
    end

    # Blocks until the socket closes — the reconnect loop is the liveness
    # owner. The box can end the socket silently mid-run (the prior app's
    # run 434), and a half-open socket fires no close event at all: the
    # hold loop's ping probe is what turns that into a reconnect.
    def self.relay_until_closed
      hold_open(WebSocket::Client::Simple.connect(websocket_url(client_id: CLIENT_ID)))
    rescue StandardError => error
      Rails.logger.warn "[box-listener] relay died: #{ error.class }: #{ error.message }"
    end

    # Wires the socket's callbacks and blocks until close or the watchdog's
    # ping goes unanswered mid-render.
    # :reek:TooManyStatements — five wire hooks and the hold loop are one
    # connection ritual; splitting it hides the wiring.
    # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength -- one connection ritual
    def self.hold_open(socket)
      closed = false
      last_activity = monotonic_now
      # The emitter runs callbacks with instance_exec on the SOCKET, so a
      # bare `relay` or `monotonic_now` resolves against the socket and
      # NoMethodErrors — every frame swallowed, silently. Bind both to
      # this module BEFORE registering; the closures carry the receivers.
      clock = method(:monotonic_now)
      socket.on(:open) do
        Rails.logger.info '[box-listener] connected'
        last_activity = clock.call
      end
      router = method(:relay)
      socket.on(:message) do |message|
        last_activity = clock.call
        router.call(message)
      end
      socket.on(:error) do |error|
        Rails.logger.warn "[box-listener] socket error #{ error.class }: #{ error.message }"
      end
      socket.on(:close) { closed = true }
      pinged_at = nil
      until closed
        sleep 0.5
        pinged_at = watchdog_tick(socket, last_activity, pinged_at)
      end
    end

    # One watchdog tick: idle when no run is rendering; otherwise probes a
    # socket silent past STALE_GAP with a ping and closes it when the grace
    # passes with no answer (any frame, the pong included, refreshes the
    # clock).
    def self.watchdog_tick(socket, last_activity, pinged_at)
      return pinged_at unless render_active?
      return if answered?(pinged_at, last_activity)

      pinged_at ||= probe_if_silent(socket, last_activity)
      expire(socket, pinged_at) if pinged_at
      pinged_at
    end

    def self.answered?(pinged_at, last_activity)
      pinged_at && last_activity > pinged_at
    end

    def self.probe_if_silent(socket, last_activity)
      ping(socket) if monotonic_now - last_activity >= STALE_GAP
    end

    def self.expire(socket, pinged_at)
      return if monotonic_now - pinged_at < PING_GRACE

      Rails.logger.warn '[box-listener] socket silent mid-render — reconnecting'
      socket.close
    end

    def self.ping(socket)
      sent_at = monotonic_now
      # rubocop:disable-next Style/Send -- the gem's frame API is Client#send, not Object#send.
      socket.send('', type: :ping)
      sent_at
    end

    # Whether the box is rendering, cached for RENDER_POLL_INTERVAL: the
    # hold loop reads the record at most once per interval instead of
    # polling Postgres twice a second forever.
    def self.render_active?
      now = monotonic_now
      return @render_active if @render_checked_at && now - @render_checked_at < RENDER_POLL_INTERVAL

      @render_checked_at = now
      @render_active = Comfy::Run.exists?(status: 'rendering')
    end

    def self.monotonic_now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end

    # Text frames are execution events; binary frames are previews
    # targeted at the submitting client — the gate means at most one run
    # is rendering, so the frame is attributed to it. Control frames (the
    # watchdog's pongs) carry nothing to relay.
    def self.relay(message)
      return relay_preview(message.data) if message.type == :binary
      return unless message.type == :text

      event = JSON.parse(message.data)
      Rails.logger.info "[box-listener] event #{ event['type'] }"
      store_outputs(event) if event['type'] == 'executed'
    rescue JSON::ParserError
      nil
    rescue StandardError => error
      Rails.logger.warn "[box-listener] relay failed: #{ error.class }: #{ error.message }"
    end

    # The preview relay: decode the frame, attribute it to the rendering
    # run (the gate's one render), and broadcast the pixels as a data URL
    # on the run's own stream. Throttled by PREVIEW_GAP. Best-effort: a
    # failed frame is dropped decoration, never a run error.
    # :reek:NilCheck -- nil is the real state: a find_by miss means no run
    # is rendering, and there is nothing to paint.
    def self.relay_preview(frame)
      run = Comfy::Run.find_by(status: 'rendering')
      return if run.nil?
      return if throttled?

      data_url = preview_data_url(frame)
      Fenix::Signals.broadcast_preview(run, data_url) if data_url
    rescue StandardError => error
      Rails.logger.warn "[box-listener] preview relay failed: #{ error.class }: #{ error.message }"
    end

    # The relay is one thread, so the gap timestamp is module state by
    # construction — Solid Cable polls Postgres per broadcast, and a
    # half-second gap keeps the stream live without flooding it.
    def self.throttled?
      now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      return true if now - (@last_preview_at || 0.0) < PREVIEW_GAP

      @last_preview_at = now
      false
    end

    # The frame's first eight bytes are the box's header — a 4-byte event
    # type (1 = preview), then a 4-byte image-type code (1 = JPEG,
    # 2 = PNG), big-endian integers both; the pixels follow. The
    # 'JPEG'/'PNG' string anatomy in chimera's comments is wrong — its
    # decoder only survives by defaulting every non-'PNG' to jpeg. An
    # undersized or unknown-type frame is not a preview; drop it.
    # :reek:NilCheck -- nil means undecodable, the caller drops it.
    def self.preview_data_url(frame)
      return if frame.bytesize < 8

      mime = case frame.byteslice(4, 4).unpack1('N')
      when 1
        'image/jpeg'
      when 2
        'image/png'
      end
      return if mime.nil?

      "data:#{ mime };base64,#{ Base64.strict_encode64(frame.byteslice(8..)) }"
    end

    # The completion path's own store: the ws executed event races the
    # history poll — if the poll wins, the run completes before the event
    # attributes and the delivery is lost (run 51's blank tile). History
    # is the truth, so the settling job stores from the same entry it
    # settled on. The listener's dedupe keeps this idempotent with the
    # live path.
    def self.store_history_outputs(run, entry)
      (entry['outputs'] || {}).each do |node_id, output|
        output['images'].to_a.each { |image| store_output(run, node_id, image) }
      end
    end

    # :reek:NilCheck -- nil is a real state here: a find_by miss means the
    # executed event is foreign to fenix, and there is nothing to do.
    def self.store_outputs(event)
      run = Comfy::Run.find_by(prompt_id: event.dig('data', 'prompt_id'), status: 'rendering')
      return if run.nil?

      images = event.dig('data', 'output', 'images').to_a
      return if images.empty?

      node_id = event.dig('data', 'node').to_s
      images.each { |image| store_output(run, node_id, image) }
      Fenix::Signals.broadcast_stage(run)
    end

    def self.store_output(run, node_id, image)
      return unless image['type'] == 'output'
      return if run.outputs.exists?(node_id: node_id, variant: 'final')

      attach_output(run, node_id, image)
    rescue ActiveRecord::RecordNotUnique
      nil
    rescue StandardError => error
      Rails.logger.warn "[box-listener] output store failed run=#{ run.id }: #{ error.class }: #{ error.message }"
    end

    # Fetch the bytes, attach them to a new output row, and mirror them —
    # best-effort by contract: a failed store never fails the run. Create +
    # attach share one transaction so a partial failure rolls the row back
    # and the dedupe lets the next event retry; the mirror write runs after
    # commit so a mirror failure never rolls back the attachment (the
    # app's truth).
    def self.attach_output(run, node_id, image)
      bytes = Clients.fetch_image(
        filename: image['filename'],
        subfolder: image['subfolder'],
        type: image['type'],
      )
      Comfy::Output.transaction do
        output = run.outputs.create!(node_id: node_id, variant: 'final')
        output.image.attach(io: StringIO.new(bytes), filename: image['filename'], content_type: 'image/png')
      end
      Mirror.store(run, image, bytes)
    end

    def self.websocket_url(client_id:)
      base = URI.parse(ENV.fetch('FENIX_COMFY_BASE_URL'))
      scheme = base.scheme == 'https' ? 'wss' : 'ws'
      "#{ scheme }://#{ base.host }#{ ":#{ base.port }" if base.port }/ws?clientId=#{ client_id }"
    end
  end
end
