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
    # targeted at the submitting client — ignored until previews are a
    # plan piece.
    def self.relay(message)
      return unless message.type == :text

      event = JSON.parse(message.data)
      Rails.logger.info "[box-listener] event #{ event['type'] }"
      store_outputs(event) if event['type'] == 'executed'
    rescue JSON::ParserError
      nil
    rescue StandardError => error
      Rails.logger.warn "[box-listener] relay failed: #{ error.class }: #{ error.message }"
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
    rescue Client::Error, Client::Unavailable => error
      Rails.logger.warn "[box-listener] output fetch failed run=#{ run.id }: #{ error.message }"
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
