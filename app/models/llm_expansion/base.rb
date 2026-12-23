# The expansion strategies' shared plumbing: the HTTP call to the batch
# LLM endpoint (OpenAI chat-completions shape, env trio FENIX_PIPELINE_*),
# the retry law (two retries on transient, immediate on permanent), and
# the untrusted-output validation. Subclasses own only their prompts.
require 'net/http'
require 'openssl'
require 'json'
require 'uri'

module LLMExpansion
  class Base
    CONNECT_TIMEOUT = 3
    READ_TIMEOUT = 120
    UNREACHABLE_ERRORS = [
      EOFError,
      SystemCallError,
      SocketError,
      Net::OpenTimeout,
      Net::ReadTimeout,
      Timeout::Error,
      Net::HTTPBadResponse,
      OpenSSL::SSL::SSLError,
    ].freeze

    STYLE_HINT = <<~PROMPT
      Style hint: the image is generated with LoRA trigger phrases — %{phrases}.
      Infer the style and medium those phrases imply and write the scene in that
      style instead of assuming photography. Never repeat, quote, or expand on the
      trigger phrases themselves, and omit camera, film, or other medium details
      that contradict the implied style.
    PROMPT

    def self.expand(instruction, depth:, trigger_phrases: [])
      body = chat_body(system_prompt_for(depth, trigger_phrases), instruction)
      response = with_retries { post(completions_path, body) }
      validate(extract(response))
    end

    # The depth picks the class's own prompt constant. Resolution goes
    # through const_get on the RECEIVER — a constant named lexically
    # here would resolve against Base, which has none (subclasses are
    # not in Base's ancestors, so the lexical name NameErrors even when
    # the method runs on the subclass).
    def self.prompt_constant_for(depth)
      case depth
      when 'lean'
        const_get(:LEAN_PROMPT)
      when 'robust'
        const_get(:ROBUST_PROMPT)
      else
        raise LLMExpansion::Failed, "unknown expansion depth #{ depth.inspect }"
      end
    end

    def self.system_prompt_for(depth, trigger_phrases)
      prompt = prompt_constant_for(depth)
      return prompt if trigger_phrases.empty?

      "#{ prompt }\n\n#{ format(STYLE_HINT, phrases: trigger_phrases.join(' | ')) }"
    end
    private_class_method :system_prompt_for

    def self.chat_body(system_prompt, instruction)
      JSON.generate(
        model: ENV.fetch('FENIX_PIPELINE_LLM_MODEL'),
        messages: [
          { role: 'system', content: system_prompt },
          { role: 'user', content: instruction },
        ],
        temperature: 0.8,
      )
    end
    private_class_method :chat_body

    def self.with_retries
      attempts = 0
      begin
        yield
      rescue LLMExpansion::TransientError
        attempts += 1
        raise if attempts > 2

        sleep LLMExpansion::RETRY_BACKOFF * attempts
        retry
      end
    end
    private_class_method :with_retries

    # The base URL may carry a path prefix (/v1) — Net::HTTP requests
    # take root-relative paths, so the prefix must be joined on.
    def self.completions_path
      "#{ uri.path.chomp('/') }/chat/completions"
    end
    private_class_method :completions_path

    def self.post(path, body)
      response = http.request(request_for(path, body))
      interpret(response)
    rescue *UNREACHABLE_ERRORS => error
      raise LLMExpansion::TransientError, "the expansion endpoint is unreachable: #{ error.class }"
    end
    private_class_method :post

    # The status vocabulary: 2xx passes through, transient statuses are
    # retryable, credentials rejections and anything else are permanent.
    # rubocop:disable-next Metrics/MethodLength -- the status vocabulary arms are the contract.
    def self.interpret(response)
      code = response.code.to_i
      case code
      when 200..299
        response
      when *LLMExpansion::TRANSIENT_STATUSES
        raise LLMExpansion::TransientError, "the expansion endpoint answered #{ code }"
      when 401, 403
        raise LLMExpansion::Failed, "the expansion endpoint rejected the credentials (#{ code })"
      else
        raise LLMExpansion::Failed, "the expansion endpoint answered #{ code }"
      end
    end
    private_class_method :interpret

    # rubocop:disable-next Style/StringHashKeys -- HTTP header names are strings to Net::HTTP.
    def self.request_for(path, body)
      request = Net::HTTP::Post.new(path, 'Content-Type' => 'application/json')
      request['Authorization'] = "Bearer #{ ENV.fetch('FENIX_PIPELINE_LLM_API_KEY') }"
      request.body = body
      request
    end
    private_class_method :request_for

    def self.http
      Net::HTTP.new(uri.host, uri.port).tap do |connection|
        connection.use_ssl = uri.scheme == 'https'
        connection.open_timeout = CONNECT_TIMEOUT
        connection.read_timeout = READ_TIMEOUT
      end
    end
    private_class_method :http

    def self.uri
      @uri ||= URI.parse(ENV.fetch('FENIX_PIPELINE_LLM_BASE_URL'))
    end
    private_class_method :uri

    def self.extract(response)
      parsed = JSON.parse(response.body)
      unless parsed.is_a?(Hash)
        raise LLMExpansion::TransientError, 'the expansion endpoint returned a non-object response'
      end

      parsed.dig('choices', 0, 'message', 'content').to_s.strip
    rescue JSON::ParserError
      raise LLMExpansion::TransientError, 'the expansion endpoint returned a non-JSON response'
    end
    private_class_method :extract

    # The LLM's response is untrusted input: an unusable response is a
    # failed expansion stage, never a prompt — an error string must
    # never reach Comfy as the positive prompt.
    def self.validate(text)
      raise LLMExpansion::Failed, 'the expansion came back empty' if text.empty?
      if text.length > LLMExpansion::MAX_PROMPT_LENGTH
        raise LLMExpansion::Failed,
          "the expansion came back implausibly long (#{ text.length } characters)"
      end
      if text.match?(/\A\s*(sorry|i cannot|i can't|as an ai|error)\b/i)
        raise LLMExpansion::Failed,
          'the expansion came back as a refusal'
      end

      text
    end
    private_class_method :validate
  end
end
