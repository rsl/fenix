module Comfy
  module Nodes
    class KSampler < Comfy::Node
      class_type 'KSampler'

      input :model, :positive, :negative, :latent_image
      widget :seed, :steps, :cfg, :sampler_name, :scheduler, :denoise
      output :latent
    end
  end
end
