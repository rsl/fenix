module Comfy
  module Nodes
    class CFGGuider < Comfy::Node
      class_type 'CFGGuider'

      input :model, :positive, :negative
      widget :cfg
      output :guider
    end
  end
end
