# The only JSON boundary for Comfy::Run::T2I#params. load accepts the raw
# value (JSON string from the database, or a Hash assigned in Ruby) and
# returns the Parameters Data — unknown keys, missing keys, and wrong
# types raise. dump emits the clean hash; nil deserializes to a fresh
# default rather than a nil param bag.
module Comfy
  class Run
    class T2I
      module ParametersCoder
        DEFAULT_PARAMETERS = Comfy::Run::T2I::Parameters.new(width: 1024, height: 1024, cfg: 4.0)

        def self.load(raw)
          return default if raw.blank?

          json = raw.is_a?(String) ? JSON.parse(raw) : raw
          Comfy::Run::T2I::Parameters.from_hash(json)
        end

        def self.dump(parameters)
          case parameters
          when Comfy::Run::T2I::Parameters then JSON.generate(parameters.to_h)
          when Hash then JSON.generate(parameters)
          else raise ArgumentError, "cannot dump #{ parameters.class } as t2i parameters"
          end
        end

        def self.default
          DEFAULT_PARAMETERS
        end
      end
    end
  end
end
