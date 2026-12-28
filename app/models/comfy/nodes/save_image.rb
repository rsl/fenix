module Comfy
  module Nodes
    class SaveImage < Comfy::Node
      class_type 'SaveImage'

      input :images
      widget :filename_prefix
    end
  end
end
