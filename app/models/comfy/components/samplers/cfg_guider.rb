module Comfy
  module Components
    module Samplers
      # The CFG guider: the model and both conditionings come from wiring,
      # cfg from the voice.
      class CFGGuider < Comfy::Component
        consumes :model, :positive_conditioning, :negative_conditioning

        node :guider, Comfy::Nodes::CFGGuider,
          model: port(:model),
          positive: port(:positive_conditioning),
          negative: port(:negative_conditioning),
          cfg: '{param:cfg}'

        produces :guider, from: :guider
      end
    end
  end
end
