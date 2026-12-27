module Comfy
  class Component
    module Loaders
      # The shared checkpoint loader: one CheckpointLoaderSimple producing
      # model/clip/vae — the checkpoint family's private loading strategy.
      # The file name rides as a param: the model's preset supplies
      # checkpoint_name (the checkpoint DSL does it).
      class Checkpoint < Comfy::Component
        node :checkpoint, Comfy::Node::CheckpointLoaderSimple,
          ckpt_name: '{param:checkpoint_name}'

        produces :model, from: :checkpoint
        produces :clip, from: :checkpoint
        produces :vae, from: :checkpoint
      end
    end
  end
end
