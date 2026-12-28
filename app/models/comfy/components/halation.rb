# The halation stage: one DarkroomHalation node. Preset and strength are
# form knobs; the physical tail fields ride chimera's chain literals
# (ring_radius 8.0, tail_length 40.0, ring_tail_balance 0.65,
# ah_strength 0.4, halo_r 1.0, halo_g 0.32, halo_b 0.1,
# highlight_knee 0.0) — the preset owns the halo weights unless Custom.
module Comfy
  module Components
    class Halation < PostStage
      DEFAULT_PRESET = 'CineStill 800T'
      DEFAULT_STRENGTH = 0.35

      stage :halation,
        toggle: :halation_on,
        binding: Comfy::Nodes::DarkroomHalation,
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
        }
    end
  end
end
