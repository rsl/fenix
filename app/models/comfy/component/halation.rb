# The halation stage: one DarkroomHalation node. Off means no nodes —
# the linker passes the upstream image straight through. Preset and
# strength are form knobs; the physical tail fields ride chimera's chain
# literals (ring_radius 8.0, tail_length 40.0, ring_tail_balance 0.65,
# ah_strength 0.4, halo_r 1.0, halo_g 0.32, halo_b 0.1,
# highlight_knee 0.0) — the preset owns the halo weights unless Custom.
module Comfy
  class Component
    class Halation < Comfy::Component
      DEFAULT_PRESET = 'CineStill 800T'
      DEFAULT_STRENGTH = 0.35

      consumes :images
      produces :images, from: :halation

      def self.nodes_for(params)
        return {} unless params[:halation_on]

        {
          halation: {
            binding: Comfy::Node::DarkroomHalation,
            fields: {
              image: port(:images),
              preset: '{param:halation_preset}',
              strength: '{param:halation_strength}',
              ring_radius: 8.0,
              tail_length: 40.0,
              ring_tail_balance: 0.65,
              ah_strength: 0.4,
              halo_r: 1.0,
              halo_g: 0.32,
              halo_b: 0.1,
              highlight_knee: 0.0,
            },
          },
        }
      end
    end
  end
end
