module Comfy
  module Nodes
    class CheckpointLoaderSimple < Comfy::Node
      class_type 'CheckpointLoaderSimple'

      widget :ckpt_name
      output :model, :clip, :vae
    end
  end
end
