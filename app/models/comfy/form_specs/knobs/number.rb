# The number knob: a bounded, stepped numeric input. A required knob
# carries a default; an optional one may be left blank (the seed override).
module Comfy
  module FormSpecs
    module Knobs
      class Number < Knob
        attr_reader :bounds, :step, :default

        def self.kind = :number

        def initialize(key:, bounds:, step:, default: nil, optional: false, half: false)
          super(key: key, optional: optional, half: half)
          @bounds = bounds
          @step = step
          @default = default
          fail_with 'step must be positive' if step <= 0
          fail_with 'default must sit within bounds' if default && !bounds.cover?(default)
          fail_with 'a required knob needs a default' if default.blank? && !optional
          freeze
        end

        def validation_error(raw)
          number = Float(resolve(raw))
          return if bounds.cover?(number)

          "must be between #{ bounds.min } and #{ bounds.max }"
        rescue ArgumentError, TypeError
          'must be a number'
        end

        # An integer default keeps integer params (steps, dimensions);
        # a float default keeps floats.
        def coerce(raw)
          default.is_a?(Integer) ? Integer(raw) : Float(raw)
        end
      end
    end
  end
end
