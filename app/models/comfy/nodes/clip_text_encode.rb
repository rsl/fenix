module Comfy
  module Nodes
    class CLIPTextEncode < Comfy::Node
      class_type 'CLIPTextEncode'

      input :clip
      widget :text
      output :conditioning
    end
  end
end
