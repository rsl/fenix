module Comfy
  module Components
    module Loaders
      # The text encoder's loader: a CLIP file plus its family type.
      class CLIP < Comfy::Component
        node :clip, Comfy::Nodes::CLIPLoader,
          clip_name: '{param:clip_name}',
          type: '{param:type}'

        produces :clip, from: :clip
      end
    end
  end
end
