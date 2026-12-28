module Comfy
  module Nodes
    # Krea 2's prompt-enhancing model patch (custom node). The hyphenated
    # ComfyUI class_type is kept verbatim; the constant can't carry hyphens.
    class Krea2TEnhancerAdvanced < Comfy::Node
      class_type 'Krea2T-Enhancer-Advanced'

      input :model
      widget :enabled, :strength, :text_scale, :debug
      output :model
    end
  end
end
