# The toggle knob: a stage's on/off switch. The default is required — a
# toggle without a resting state is a spec bug. The kit renders it inside
# a toggle cell (checked box over a hidden off field, so an unchecked
# submit still posts 'false'); the cell owns the clickable title and the
# dimmed-off state.
module Comfy
  module FormSpecs
    module Knobs
      class Toggle < Knob
        attr_reader :default

        def self.kind = :toggle

        # The posted toggle vocabulary: booleans pass, the kit's posted
        # strings ('true' from the checked box, 'false' from the hidden off
        # field, 'on'/'off' aliases) map; anything else raises.
        def self.coerce_flag(raw)
          return raw if raw.in?([true, false])

          case raw.to_s
          when 'true', 'on'
            true
          when 'false', 'off', ''
            false
          else
            raise ArgumentError, "not a stage flag: #{ raw.inspect }"
          end
        end

        def initialize(key:, default:, optional: false, half: false)
          super(key: key, optional: optional, half: half)
          @default = default
          fail_with 'default must be true or false' unless default.in?([true, false])
          freeze
        end

        def validation_error(raw)
          return if raw.blank?

          self.class.coerce_flag(raw)
          nil
        rescue ArgumentError
          'is not a valid choice'
        end

        def coerce(raw) = self.class.coerce_flag(raw)
      end
    end
  end
end
