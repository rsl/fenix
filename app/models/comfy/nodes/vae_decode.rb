module Comfy
  module Nodes
    class VAEDecode < Comfy::Node
      class_type 'VAEDecode'

      input :samples, :vae
      output :images
    end
  end
end
