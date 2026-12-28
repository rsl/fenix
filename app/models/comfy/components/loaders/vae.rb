module Comfy
  module Components
    module Loaders
      # The offload-controllable VAE loader Krea 2 prefers over the core
      # VAELoader.
      class VAE < Comfy::Component
        node :vae, Comfy::Nodes::VAEUtilsCustomVAELoader,
          vae_name: '{param:vae_name}',
          disable_offload: '{param:disable_offload}',
          precision: '{param:precision}'

        produces :vae, from: :vae
      end
    end
  end
end
