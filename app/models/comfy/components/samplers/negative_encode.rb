module Comfy
  module Components
    module Samplers
      # The negative prompt encode: the run's negative prompt rides as a
      # param, the clip comes from wiring.
      class NegativeEncode < Comfy::Component
        consumes :clip

        node :encode, Comfy::Nodes::CLIPTextEncode,
          clip: port(:clip),
          text: '{param:negative_prompt}'

        produces :negative_conditioning, from: :encode
      end
    end
  end
end
