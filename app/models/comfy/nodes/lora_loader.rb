module Comfy
  module Nodes
    # The generic dual loader: applies a LoRA to both the diffusion model
    # and CLIP — user LoRAs chain through one of these per entry. The
    # model-only variant exists for Krea2's fixed chain; this one is the
    # loose-LoRA stage's building block.
    class LoRALoader < Comfy::Node
      class_type 'LoraLoader'

      input :model, :clip
      widget :lora_name, :strength_model, :strength_clip
      output :model, :clip
    end
  end
end
