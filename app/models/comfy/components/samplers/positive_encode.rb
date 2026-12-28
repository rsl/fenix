module Comfy
  module Components
    module Samplers
      # The positive prompt encode: the run's positive prompt rides as a
      # param, the clip comes from wiring.
      class PositiveEncode < Comfy::Component
        consumes :clip

        node :encode, Comfy::Nodes::CLIPTextEncode,
          clip: port(:clip),
          text: '{param:positive_prompt}'

        produces :positive_conditioning, from: :encode
      end
    end
  end
end
