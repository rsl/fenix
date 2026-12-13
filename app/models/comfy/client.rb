# The box's HTTP boundary: submit a graph, poll history, probe health.
# Environment-only base URL. Tight timeouts — a dead box fails in seconds.
# Typed failures: Unavailable (network-level) and Error (the box answered
# with a failure), so callers can distinguish breaker-worthy unreachable
# from a rejected payload.
require 'net/http'
require 'json'
require 'uri'

module Comfy
  class Client
    class Error < StandardError; end
    class Unavailable < StandardError; end

    CONNECT_TIMEOUT = 3
    READ_TIMEOUT = 10

    class << self
      # POST /prompt — the graph in API format, wrapped in the prompt
      # envelope the endpoint expects, submitted under the box listener's
      # client id (execution events ride only to the submitting client).
      # Returns the prompt_id the box assigns; a validation failure on
      # the box is an Error with the box's own message.
      def submit(payload)
        response = post('/prompt', { prompt: payload, client_id: BoxListener::CLIENT_ID })
        prompt_id = parsed(response)['prompt_id']
        raise Error, 'the box accepted the graph but returned no prompt_id' if prompt_id.blank?

        prompt_id
      rescue JSON::ParserError
        raise Error, 'the box returned a non-JSON response to /prompt'
      end

      # GET /history/:id — the run's entry once finished, {} until then.
      # Returns the parsed body; unknown runs read as empty.
      def history(prompt_id)
        parsed(get("/history/#{ prompt_id }"))
      rescue JSON::ParserError
        raise Error, 'the box returned a non-JSON response to /history'
      end

      # GET /view — the stored bytes of one image on the box. The query
      # names the file; the mirror writes it under the run's date.
      def fetch_image(filename:, subfolder: nil, type: 'output')
        query = URI.encode_www_form({ filename: filename, subfolder: subfolder, type: type }.compact)
        response = get("/view?#{ query }")
        raise Error, "the box answered #{ response.code } for /view" unless response.code.to_s.start_with?('2')

        response.body
      end

      # GET /api/lm/loras/list — one page of the Lora Manager plugin's
      # library (the trigger-words and display-name source). The shape
      # flipped between bare array and enveloped hash across plugin
      # versions; parsed returns whichever came.
      def lm_loras_page(page)
        parsed(get("/api/lm/loras/list?page=#{ page }"))
      rescue JSON::ParserError
        raise Error, 'the box returned a non-JSON response to the lora library'
      end

      # GET /system_stats — cheap liveness probe for the box breaker.
      def reachable?
        get('/system_stats')
        true
      rescue Unavailable
        false
      end

      private

      def get(path)
        request(Net::HTTP::Get.new(path))
      end

      def post(path, payload)
        # rubocop:disable-next Style/StringHashKeys -- HTTP header names are strings to Net::HTTP.
        request = Net::HTTP::Post.new(path, 'Content-Type' => 'application/json')
        request.body = JSON.generate(payload)
        request(request)
      end

      def request(request)
        http.start { |connection| connection.request(request) }
        # SystemCallError covers the Errno:: classes; the timeout family
        # joins it — one typed failure, breaker-worthy.
      rescue SystemCallError, SocketError, Net::OpenTimeout, Net::ReadTimeout, Timeout::Error => error
        raise Unavailable, "the box is unreachable: #{ error.class }"
      end

      def parsed(response)
        unless response.code.to_s.start_with?('2')
          raise Error, "the box answered #{ response.code }: #{ response.body.to_s[0, 500] }"
        end

        JSON.parse(response.body)
      end

      def http
        Net::HTTP.new(uri.host, uri.port).tap do |connection|
          connection.use_ssl = uri.scheme == 'https'
          connection.open_timeout = CONNECT_TIMEOUT
          connection.read_timeout = READ_TIMEOUT
        end
      end

      def uri
        @uri ||= URI.parse(ENV.fetch('FENIX_COMFY_BASE_URL'))
      end
    end
  end
end
