module Comfy
  class Node
    class ChimeraDither < Comfy::Node
      class_type 'ChimeraDither'

      input :image
      widget :strength
      output :images
    end
  end
end
