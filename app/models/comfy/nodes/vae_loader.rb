module Comfy
  module Nodes
    class VAELoader < Comfy::Node
      class_type 'VAELoader'

      widget :vae_name
      output :vae
    end
  end
end
