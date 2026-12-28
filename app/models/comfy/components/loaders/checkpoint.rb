module Comfy
  module Components
    module Loaders
      # The shared checkpoint loader: one CheckpointLoaderSimple producing
      # model/clip/vae — the checkpoint family's private loading strategy.
      # The file name rides as a param: a model row's loader_file fills
      # checkpoint_name.
      class Checkpoint < Comfy::Component
        file_param :checkpoint_name
        discovery_input :ckpt_name

        node :checkpoint, Comfy::Nodes::CheckpointLoaderSimple,
          ckpt_name: '{param:checkpoint_name}'

        produces :model, from: :checkpoint
        produces :clip, from: :checkpoint
        produces :vae, from: :checkpoint
      end
    end
  end
end
