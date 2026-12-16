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
  module BoxListener
    RECONNECT_DELAY = 3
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
    # run 434), so waiting on the close event here, not on the connect
    # call, is what keeps the relay alive across it.
    def self.relay_until_closed
      hold_open(WebSocket::Client::Simple.connect(websocket_url(client_id: CLIENT_ID)))
    rescue StandardError => error
      Rails.logger.warn "[box-listener] relay died: #{ error.class }: #{ error.message }"
    end

    # Wires the socket's callbacks and blocks until close.
    # :reek:TooManyStatements — five wire hooks and the hold loop are one
    # connection ritual; splitting it hides the wiring.
    def self.hold_open(socket)
      closed = false
      socket.on(:open) { Rails.logger.info '[box-listener] connected' }
      # The emitter runs callbacks with instance_exec on the SOCKET, so a
      # bare `relay` resolves against the socket and NoMethodErrors —
      # every frame swallowed, silently. Bind the router to this module
      # BEFORE registering; the closure carries the receiver.
      router = method(:relay)
      socket.on(:message) { |message| router.call(message) }
      socket.on(:error) { |error| Rails.logger.warn "[box-listener] socket error #{ error.class }: #{ error.message }" }
      socket.on(:close) { closed = true }
      sleep 0.2 until closed
    end

    # Text frames are execution events; binary frames are previews
    # targeted at the submitting client — the gate means at most one run
    # is rendering, so the frame is attributed to it.
    def self.relay(message)
      return relay_preview(message.data) if message.type == :binary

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
    # on the run's own stream. Throttled — Solid Cable polls Postgres, so
    # every frame is a row; a half-second gap keeps the stream live
    # without flooding it. Best-effort: a failed frame is dropped
    # decoration, never a run error.
    PREVIEW_GAP = 0.5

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
      when 1 then 'image/jpeg'
      when 2 then 'image/png'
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
    # best-effort by contract: a failed store never fails the run.
    def self.attach_output(run, node_id, image)
      bytes = Client.fetch_image(filename: image['filename'], subfolder: image['subfolder'], type: image['type'])
      output = run.outputs.create!(node_id: node_id, variant: 'final')
      output.image.attach(io: StringIO.new(bytes), filename: image['filename'], content_type: 'image/png')
      Mirror.store(run, image, bytes)
    end

    def self.websocket_url(client_id:)
      base = URI.parse(ENV.fetch('FENIX_COMFY_BASE_URL'))
      scheme = base.scheme == 'https' ? 'wss' : 'ws'
      "#{ scheme }://#{ base.host }#{ ":#{ base.port }" if base.port }/ws?clientId=#{ client_id }"
    end
  end
end
