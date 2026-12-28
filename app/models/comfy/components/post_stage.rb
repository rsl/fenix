# The print-finishing chain's shared stage shape: one node behind a
# toggle knob, consuming and producing the single `images` port. Off
# means no nodes — the linker passes the decoded image straight through
# to whatever wires in; emptiness lives in params, never in a composition
# branch. The finishing chain speaks one port name end to end — `images`,
# decode's output. The linker splices an off stage by looking up the wire
# under the produced port's name, so a stage may never rename what it
# consumes; the box's own output labels (Image Grain Add 'IMAGE',
# ChimeraDither 'IMAGE') live only at slot 0, which is the truth that
# matters.
module Comfy
  module Components
    class PostStage < Comfy::Component
      # The stage declaration: its node name, the params toggle that
      # switches it on, the box node binding, and the node's fields. The
      # stage consumes and produces the single `images` port.
      def self.stage(name, toggle:, binding:, fields:)
        consumes :images
        produces :images, from: name
        @stage_name = name
        @toggle = toggle
        @binding = binding
        @fields = fields
      end

      def self.nodes_for(params)
        return {} unless params[@toggle]

        { @stage_name => { binding: @binding, fields: @fields } }
      end
    end
  end
end
