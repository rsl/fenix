module Comfy
  class Node
    class KSamplerSelect < Comfy::Node
      class_type 'KSamplerSelect'

      widget :sampler_name
      output :sampler
    end
  end
end
