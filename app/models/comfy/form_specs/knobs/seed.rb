# The seed knob: a fixed uint64 the caller may pin. Inherently optional —
# blank means the run generates one at submit and records it. The kit's
# seed renderer adds the affordances (roll a new random seed, reuse the
# last run's seed); the kind owns only the range and the optionality.
module Comfy
  module FormSpecs
    module Knobs
      class Seed < Knob
        BOUNDS = 0..((2**64) - 1)

        def self.kind = :seed

        def initialize(key:)
          super(key: key, optional: true)
          freeze
        end

        def bounds = BOUNDS

        def step = 1

        def default = nil
      end
    end
  end
end
