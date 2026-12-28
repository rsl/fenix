# The box's HTTP boundary: submit a graph, poll history, probe health.
# Environment-only base URL. Tight timeouts — a dead box fails in seconds.
# Typed failures: Unavailable (network-level) and Error (the box answered
# with a failure), so callers can distinguish breaker-worthy unreachable
# from a rejected payload.
require 'net/http'
require 'openssl'
require 'json'
require 'uri'

module Comfy
  module Clients
    CONNECT_TIMEOUT = 3
    READ_TIMEOUT = 10

    # POST /prompt — the graph in API format, wrapped in the prompt
    # envelope the endpoint expects, submitted under the box listener's
    # client id (execution events ride only to the submitting client).
    # Returns the prompt_id the box assigns; a validation failure on
    # the box is an Error with the box's own message, an internal
    # failure a BoxFailure.
    def self.submit(payload)
      response = post('/prompt', { prompt: payload, client_id: BoxListener::CLIENT_ID })
      prompt_id = parsed(response)['prompt_id']
      raise BoxFailure, 'the box accepted the graph but returned no prompt_id' if prompt_id.blank?

      prompt_id
    rescue JSON::ParserError
      raise BoxFailure, 'the box returned a non-JSON response to /prompt'
    end

    # GET /history/:id — the run's entry once finished, {} until then.
    # Returns the parsed body; unknown runs read as empty.
    def self.history(prompt_id)
      parsed(get("/history/#{ prompt_id }"))
    rescue JSON::ParserError
      raise BoxFailure, 'the box returned a non-JSON response to /history'
    end

    # GET /object_info — the box's node catalog: each node class's input
    # definitions, whose required lists carry the files the box sees
    # (checkpoints, diffusion models). Discovery reads the parsed body.
    def self.object_info
      parsed(get('/object_info'))
    rescue JSON::ParserError
      raise BoxFailure, 'the box returned a non-JSON response to /object_info'
    end

    # GET /view — the stored bytes of one image on the box. The query
    # names the file; the mirror writes it under the run's date.
    def self.fetch_image(filename:, subfolder: nil, type: 'output')
      query = URI.encode_www_form({ filename: filename, subfolder: subfolder, type: type }.compact)
      body_for(get("/view?#{ query }"), '/view')
    end

    # GET a box-relative preview path from the cached LoRA library — the
    # browser names a LoRA, never a box path. Returns the raw image bytes.
    def self.fetch_preview(path)
      body_for(request(Net::HTTP::Get.new(path)), 'a preview')
    end

    def self.body_for(response, label)
      raise Error, "the box answered #{ response.code } for #{ label }" unless success?(response)

      response.body
    end
    private_class_method :body_for

    # GET /api/lm/loras/list — one page of the Lora Manager plugin's
    # library (the trigger-words and display-name source). The shape
    # flipped between bare array and enveloped hash across plugin
    # versions; parsed returns whichever came.
    def self.lm_loras_page(page)
      parsed(get("/api/lm/loras/list?page=#{ page }"))
    rescue JSON::ParserError
      raise BoxFailure, 'the box returned a non-JSON response to the lora library'
    end

    def self.get(path)
      request(Net::HTTP::Get.new(path))
    end
    private_class_method :get

    def self.post(path, payload)
      # rubocop:disable-next Style/StringHashKeys -- HTTP header names are strings to Net::HTTP.
      request = Net::HTTP::Post.new(path, 'Content-Type' => 'application/json')
      request.body = JSON.generate(payload)
      request(request)
    end
    private_class_method :post

    def self.request(request)
      http.start { |connection| connection.request(request) }
      # SystemCallError covers the Errno:: classes; the timeout family
      # and the transport/protocol failures (EOFError, HTTPBadResponse,
      # SSLError) join it — one typed failure, breaker-worthy.
    rescue *HttpTransport::UNREACHABLE_ERRORS => error
      raise Unavailable, "the box is unreachable: #{ error.class }"
    end
    private_class_method :request

    def self.parsed(response)
      raise_unless_success(response)
      JSON.parse(response.body)
    end
    private_class_method :parsed

    def self.raise_unless_success(response)
      return if success?(response)

      message = "the box answered #{ response.code }: #{ response.body.to_s[0, 500] }"
      raise(response.code.to_s.start_with?('5') ? BoxFailure : Error, message)
    end
    private_class_method :raise_unless_success

    def self.success?(response)
      response.code.to_s.start_with?('2')
    end
    private_class_method :success?

    def self.http
      HttpTransport.connection(uri, open_timeout: CONNECT_TIMEOUT, read_timeout: READ_TIMEOUT)
    end
    private_class_method :http

    def self.uri
      @uri ||= URI.parse(ENV.fetch('FENIX_COMFY_BASE_URL'))
    end
    private_class_method :uri
  end
end
