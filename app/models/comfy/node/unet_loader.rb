module Comfy
  class Node
    class UNETLoader < Comfy::Node
      class_type 'UNETLoader'

      widget :unet_name, :weight_dtype
      output :model
    end
  end
end
