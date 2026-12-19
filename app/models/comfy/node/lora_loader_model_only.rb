module Comfy
  class Node
    class LoraLoaderModelOnly < Comfy::Node
      class_type 'LoraLoaderModelOnly'

      input :model
      widget :lora_name, :strength_model
      output :model
    end
  end
end
