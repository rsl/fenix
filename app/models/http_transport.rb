# The shared Net::HTTP transport for the box and the pipeline LLM: one
# connection shape (SSL by scheme, tight timeouts) and one list of the
# network-level failures callers map to their own typed error.
require 'net/http'
require 'openssl'

module HttpTransport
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

  def self.connection(uri, open_timeout:, read_timeout:)
    Net::HTTP.new(uri.host, uri.port).tap do |connection|
      connection.use_ssl = uri.scheme == 'https'
      connection.open_timeout = open_timeout
      connection.read_timeout = read_timeout
    end
  end
end
