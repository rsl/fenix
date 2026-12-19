# The grain stage: one Image Grain Add node. Off means no nodes — the
# linker passes the upstream image straight through. Chimera's grain
# history carries: this node replaced DarkroomFilmGrain (whose
# fixed-size grain lined up into scanlines) and the Pro variant (whose
# grain scales up with resolution); weight 0.2 is the standing default —
# grain's job is the dither's floor, not a look.
module Comfy
  class Component
    class Grain < Comfy::Component
      DEFAULT_WEIGHT = 0.2

      consumes :images
      produces :images, from: :grain

      def self.nodes_for(params)
        return {} unless params[:grain_on]

        {
          grain: {
            binding: Comfy::Node::ImageGrainAdd,
            fields: {
              image: port(:images),
              weight: '{param:grain_weight}',
            },
          },
        }
      end
    end
  end
end
