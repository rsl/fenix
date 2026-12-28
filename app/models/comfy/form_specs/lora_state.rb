# The posted LoRA chip state vocabulary — loras[NAME][active/strength],
# the list-typed group's posted shape. A draft round-trip through the
# session stringifies every key; the checkbox posts 'true'/'false'
# strings.
module Comfy
  module FormSpecs
    module LoRAState
      module_function

      # The posted chip's active flag — active only on the string 'true'.
      def active?(state)
        state.to_h.symbolize_keys[:active].to_s == 'true'
      end
    end
  end
end
