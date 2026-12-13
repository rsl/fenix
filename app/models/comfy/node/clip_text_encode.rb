module Comfy
  class Node
    class CLIPTextEncode < Comfy::Node
      class_type 'CLIPTextEncode'

      input :clip
      widget :text
      output :conditioning
    end
  end
end
