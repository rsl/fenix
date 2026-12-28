# The pixel-budget math behind the dimensions knobs: the resolution is
# the side of the budget square (pixels ≈ resolution²), the aspect ratio
# spreads it, and both dimensions floor to the 16px latent quantum.
# This is the single computation of a run's dimensions — the record
# stores the result and the linker writes exactly it into the latent
# node, so the derived values are exact by construction, never an
# estimate of something the graph computes separately.
module Comfy
  module Runs
    class T2I
      module Dimensions
        LATENT_QUANTUM = 16

        def self.call(aspect, resolution)
          parts = aspect.to_s.split(':').map { |part| Integer(part, exception: false) }
          validate_input(parts, resolution)

          ratio = parts.last.to_f / parts.first
          height = Math.sqrt((resolution.to_i**2) * ratio)
          [floor_to_quantum(height / ratio), floor_to_quantum(height)]
        end

        def self.valid_ratio?(parts)
          parts.size == 2 && parts.all? { |part| part.is_a?(Integer) && part.positive? }
        end

        def self.validate_input(parts, resolution)
          raise ArgumentError, "bad aspect #{ parts.inspect }" unless valid_ratio?(parts)
          return if resolution.to_i.positive?

          raise ArgumentError, "resolution must be positive: #{ resolution.inspect }"
        end
        private_class_method :validate_input

        def self.floor_to_quantum(value)
          (value.to_i / LATENT_QUANTUM) * LATENT_QUANTUM
        end
        private_class_method :floor_to_quantum
      end
    end
  end
end
