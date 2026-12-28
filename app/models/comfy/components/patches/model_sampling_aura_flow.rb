module Comfy
  module Components
    module Patches
      # The AuraFlow sampling patch: shifts the model's sampling schedule
      # ahead of the guider for families whose voice declares it.
      class ModelSamplingAuraFlow < Comfy::Component
        consumes :model

        node :model_sampling, Comfy::Nodes::ModelSamplingAuraFlow,
          model: port(:model),
          shift: '{param:shift}',
          sampling: 'flow'

        produces :model, from: :model_sampling
      end
    end
  end
end
