module Comfy
  module Nodes
    class CLIPLoader < Comfy::Node
      class_type 'CLIPLoader'

      widget :clip_name, :type, :device
      output :clip
    end
  end
end
