module Comfy
  module Nodes
    class LoRALoaderModelOnly < Comfy::Node
      class_type 'LoraLoaderModelOnly'

      input :model
      widget :lora_name, :strength_model
      output :model
    end
  end
end
