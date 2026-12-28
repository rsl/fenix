module Comfy
  module Components
    module Patches
      # Krea 2's prompt-enhancing model patch. Its knobs default to the
      # workflow's shipped literals — a family entry or model tweak
      # overrides them.
      class Krea2TextEnhancer < Comfy::Component
        consumes :model

        param_default :enabled, true
        param_default :strength, 0.35
        param_default :text_scale, 1
        param_default :debug, false

        node :enhancer, Comfy::Nodes::Krea2TEnhancerAdvanced,
          model: port(:model),
          enabled: '{param:enabled}',
          strength: '{param:strength}',
          text_scale: '{param:text_scale}',
          debug: '{param:debug}'

        produces :model, from: :enhancer
      end
    end
  end
end
