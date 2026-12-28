module Comfy
  module Components
    module Samplers
      # The sigma schedule: the voice's scheduler_name and steps ride as
      # params over the wired model.
      class BasicScheduler < Comfy::Component
        consumes :model

        node :scheduler, Comfy::Nodes::BasicScheduler,
          model: port(:model),
          scheduler: '{param:scheduler_name}',
          steps: '{param:steps}',
          denoise: 1.0

        produces :sigmas, from: :scheduler
      end
    end
  end
end
