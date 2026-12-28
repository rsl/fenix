# The sharpening stage of the print-finishing chain: one
# DarkroomSharpeningPro node. Only amount is a form knob; the rest of
# the node's fields ride chimera's chain literals (radius 1.0, detail
# 25.0, masking 0.0, strength 1.0). Amount caps at 150 — the box's own
# max; above it the save output silently drops (chimera's sharpen_max
# note, proven there).
module Comfy
  module Components
    class Sharpening < PostStage
      # The chain default chimera's post component ships (its node
      # widget), referenced by the form spec and the params coercion —
      # one source for the value.
      DEFAULT_AMOUNT = 75.0

      stage :sharpening,
        toggle: :sharpen_on,
        binding: Comfy::Nodes::DarkroomSharpeningPro,
        fields: {
          image: port(:images),
          amount: '{param:sharpen_amount}',
          radius: 1.0,
          detail: 25.0,
          masking: 0.0,
          strength: 1.0,
        }
    end
  end
end
