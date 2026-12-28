# The grain stage: one Image Grain Add node. Chimera's grain history
# carries: this node replaced DarkroomFilmGrain (whose fixed-size grain
# lined up into scanlines) and the Pro variant (whose grain scales up
# with resolution); weight 0.2 is the standing default — grain's job is
# the dither's floor, not a look.
module Comfy
  module Components
    class Grain < PostStage
      DEFAULT_WEIGHT = 0.2

      stage :grain,
        toggle: :grain_on,
        binding: Comfy::Nodes::ImageGrainAdd,
        fields: {
          image: port(:images),
          weight: '{param:grain_weight}',
        }
    end
  end
end
