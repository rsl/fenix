module Comfy
  module Clients
    # The box answered with a rejection (4xx — the graph is at fault) —
    # distinct from Unavailable (unreachable) and BoxFailure (the box
    # itself failed).
    class Error < StandardError
    end
  end
end
