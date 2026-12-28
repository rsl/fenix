module Comfy
  module Nodes
    class DarkroomHalation < Comfy::Node
      class_type 'DarkroomHalation'

      input :image
      widget :preset, :strength, :ring_radius, :tail_length, :ring_tail_balance,
        :ah_strength, :halo_r, :halo_g, :halo_b, :highlight_knee
      output :images
    end
  end
end
