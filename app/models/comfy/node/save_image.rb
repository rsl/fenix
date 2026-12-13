module Comfy
  class Node
    class SaveImage < Comfy::Node
      class_type 'SaveImage'

      input :images
      widget :filename_prefix
    end
  end
end
