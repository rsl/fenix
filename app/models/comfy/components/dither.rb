# The dither stage: one ChimeraDither node, the print's FINAL stage —
# after grain, straight into the save. Floyd-Steinberg error diffusion
# only (chimera dropped the random-scatter mode); strength 0.07 is
# chimera's standing default and the toggle defaults OFF — the dither is
# a fix for banding, applied when a print needs it.
module Comfy
  module Components
    class Dither < PostStage
      DEFAULT_STRENGTH = 0.07

      stage :dither,
        toggle: :dither_on,
        binding: Comfy::Nodes::ChimeraDither,
        fields: {
          image: port(:images),
          strength: '{param:dither_strength}',
        }
    end
  end
end
