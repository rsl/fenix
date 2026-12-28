module Comfy
  module Components
    module Samplers
      # The advanced sampler: noise, guider, sampler, sigmas, and latent
      # all come from wiring; it produces the sampled latent.
      class SamplerCustomAdvanced < Comfy::Component
        consumes :noise, :guider, :sampler, :sigmas, :latent

        node :sampler, Comfy::Nodes::SamplerCustomAdvanced,
          noise: port(:noise),
          guider: port(:guider),
          sampler: port(:sampler),
          sigmas: port(:sigmas),
          latent_image: port(:latent)

        produces :latent, from: :sampler
      end
    end
  end
end
