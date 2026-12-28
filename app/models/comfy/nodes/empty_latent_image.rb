module Comfy
  module Nodes
    class EmptyLatentImage < Comfy::Node
      class_type 'EmptyLatentImage'

      widget :width, :height, :batch_size
      output :latent
    end
  end
end
