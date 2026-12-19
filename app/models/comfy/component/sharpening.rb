# The sharpening stage of the print-finishing chain: one
# DarkroomSharpeningPro node. Off means no nodes — the linker passes the
# decoded image straight through to whatever wires in; emptiness lives in
# params, never in a composition branch. Only amount is a form knob; the
# rest of the node's fields ride chimera's chain literals (radius 1.0,
# detail 25.0, masking 0.0, strength 1.0). Amount caps at 150 — the box's
# own max; above it the save output silently drops (chimera's sharpen_max
# note, proven there).
module Comfy
  class Component
    class Sharpening < Comfy::Component
      # The chain default chimera's post component ships (its node
      # widget), referenced by the form spec and the params coercion —
      # one source for the value.
      DEFAULT_AMOUNT = 75.0

      # The finishing chain speaks one port name end to end — `images`,
      # decode's output. The linker splices an off stage by looking up the
      # wire under the produced port's name, so a stage may never rename
      # what it consumes; the box's own output labels (Image Grain Add
      # 'IMAGE', ChimeraDither 'IMAGE') live only at slot 0, which is the
      # truth that matters.
      consumes :images
      produces :images, from: :sharpening

      def self.nodes_for(params)
        return {} unless params[:sharpen_on]

        {
          sharpening: {
            binding: Comfy::Node::DarkroomSharpeningPro,
            fields: {
              image: port(:images),
              amount: '{param:sharpen_amount}',
              radius: 1.0,
              detail: 25.0,
              masking: 0.0,
              strength: 1.0,
            },
          },
        }
      end
    end
  end
end
