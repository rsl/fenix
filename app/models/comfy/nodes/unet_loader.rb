module Comfy
  module Nodes
    class UNETLoader < Comfy::Node
      class_type 'UNETLoader'

      widget :unet_name, :weight_dtype
      output :model
    end
  end
end
