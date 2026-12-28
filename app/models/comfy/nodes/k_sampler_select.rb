module Comfy
  module Nodes
    class KSamplerSelect < Comfy::Node
      class_type 'KSamplerSelect'

      widget :sampler_name
      output :sampler
    end
  end
end
