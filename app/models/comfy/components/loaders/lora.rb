module Comfy
  module Components
    module Loaders
      # A model-only LoRA in the load role: built-in loras (turbo,
      # filterbypass) are ordinary loader pieces the family recipe chains.
      class LoRA < Comfy::Component
        consumes :model

        node :lora, Comfy::Nodes::LoRALoaderModelOnly,
          model: port(:model),
          lora_name: '{param:lora_name}',
          strength_model: '{param:strength_model}'

        produces :model, from: :lora
      end
    end
  end
end
