# The dither stage: one ChimeraDither node, the print's FINAL stage —
# after grain, straight into the save. Off means no nodes — the linker
# passes the upstream image straight through. Floyd-Steinberg error
# diffusion only (chimera dropped the random-scatter mode); strength
# 0.07 is chimera's standing default and the toggle defaults OFF — the
# dither is a fix for banding, applied when a print needs it.
module Comfy
  class Component
    class Dither < Comfy::Component
      DEFAULT_STRENGTH = 0.07

      consumes :images
      produces :images, from: :dither

      def self.nodes_for(params)
        return {} unless params[:dither_on]

        {
          dither: {
            binding: Comfy::Node::ChimeraDither,
            fields: {
              image: port(:images),
              strength: '{param:dither_strength}',
            },
          },
        }
      end
    end
  end
end
