module Comfy
  module Nodes
    class ImageGrainAdd < Comfy::Node
      class_type 'Image Grain Add'

      input :image
      widget :weight
      output :images
    end
  end
end
