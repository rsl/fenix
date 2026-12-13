# Frozen knob state for a t2i run — the closed shape behind the params
# jsonb. Unknown keys raise at construction; the coder enforces the same
# boundary against stored bytes (strict, both directions).
module Comfy
  class Run
    class T2I
      class Parameters
        include Comparable

        attr_reader :width, :height, :cfg, :steps, :sampler_name, :scheduler_name, :shift

        def self.members
          %i[width height cfg steps sampler_name scheduler_name shift]
        end

        def self.from_hash(hash)
          hash = hash.symbolize_keys
          unknown = hash.keys - members
          raise ArgumentError, "unknown parameter keys: #{ unknown.join(', ') }" if unknown.any?

          new(**hash.slice(*members))
        end

        def initialize(width:, height:, cfg:, steps:, sampler_name:, scheduler_name:, shift:)
          @width = Integer(width)
          @height = Integer(height)
          @cfg = Float(cfg)
          @steps = Integer(steps)
          @sampler_name = String(sampler_name)
          @scheduler_name = String(scheduler_name)
          @shift = Float(shift)
          freeze
        end

        def to_h
          {
            width: width,
            height: height,
            cfg: cfg,
            steps: steps,
            sampler_name: sampler_name,
            scheduler_name: scheduler_name,
            shift: shift,
          }
        end

        def <=>(other)
          to_h <=> other.to_h
        end
      end
    end
  end
end
