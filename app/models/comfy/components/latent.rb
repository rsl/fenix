# The empty latent, sized by the composition's width/height knobs.
module Comfy
  module Components
    class Latent < Comfy::Component
      knob_seed :width,  default: 1024, min: 512, max: 2048, step: 64
      knob_seed :height, default: 1024, min: 512, max: 2048, step: 64

      node :empty_latent, Comfy::Nodes::EmptyLatentImage,
        width: '{knob:width}',
        height: '{knob:height}',
        batch_size: 1

      produces :latent, from: :empty_latent
    end
  end
end
