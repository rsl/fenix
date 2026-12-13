module Comfy
  class Node
    class SamplerCustomAdvanced < Comfy::Node
      class_type 'SamplerCustomAdvanced'

      input :noise, :guider, :sampler, :sigmas, :latent_image
      output :latent, :denoised_output
    end
  end
end
