module Comfy
  module Nodes
    class RandomNoise < Comfy::Node
      class_type 'RandomNoise'

      widget :noise_seed
      output :noise
    end
  end
end
