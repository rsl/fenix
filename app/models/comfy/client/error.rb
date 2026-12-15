module Comfy
  class Client
    # The box answered with a failure (rejected graph, non-2xx, non-JSON)
    # — distinct from Unavailable so callers can tell rejection from
    # unreachability.
    class Error < StandardError
    end
  end
end
