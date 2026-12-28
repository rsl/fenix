module Comfy
  module Nodes
    class DarkroomSharpeningPro < Comfy::Node
      class_type 'DarkroomSharpeningPro'

      input :image
      widget :amount, :radius, :detail, :masking, :strength
      output :images
    end
  end
end
