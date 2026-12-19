module Comfy
  class Node
    class VAEDecode < Comfy::Node
      class_type 'VAEDecode'

      input :samples, :vae
      output :images
    end
  end
end
