module Comfy
  module Clients
    # The box could not be reached at the network level (refused,
    # timeout, socket error) — the breaker-worthy failure.
    class Unavailable < StandardError
    end
  end
end
