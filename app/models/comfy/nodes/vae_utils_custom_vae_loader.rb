module Comfy
  module Nodes
    # VAEUtils' offload-controllable VAE loader (custom node) — Krea 2's
    # loader prefers it over the core VAELoader.
    class VAEUtilsCustomVAELoader < Comfy::Node
      class_type 'VAEUtils_CustomVAELoader'

      widget :vae_name, :disable_offload, :precision
      output :vae
    end
  end
end
