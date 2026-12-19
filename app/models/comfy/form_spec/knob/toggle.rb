# The toggle knob: a stage's on/off switch. The default is required — a
# toggle without a resting state is a spec bug. The kit renders it inside
# a toggle cell (checked box over a hidden off field, so an unchecked
# submit still posts 'false'); the cell owns the clickable title and the
# dimmed-off state.
module Comfy
  class FormSpec
    class Knob
      class Toggle < Knob
        attr_reader :default

        def self.kind = :toggle

        def initialize(key:, default:, optional: false, half: false)
          super(key: key, optional: optional, half: half)
          @default = default
          fail_with 'default must be true or false' unless default.in?([true, false])
          freeze
        end
      end
    end
  end
end
