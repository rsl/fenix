module Comfy
  module Clients
    # The box answered, but the box itself failed — an internal 5xx, a
    # malformed response, or a prompt that errored during execution.
    # Distinct from Error (the box rejected the graph: 4xx) so the breaker
    # strikes real box failures and not payload rejections.
    class BoxFailure < Error
    end
  end
end
