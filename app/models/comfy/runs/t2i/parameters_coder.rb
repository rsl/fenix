# The only JSON boundary for Comfy::Runs::T2I#params. load accepts the raw
# value (JSON string from the database, or a Hash assigned in Ruby) and
# returns the Parameters bag — validated and coerced against the model's
# vocabulary. dump emits the clean hash; nil deserializes to a fresh
# default rather than a nil param bag.
module Comfy
  module Runs
    class T2I
      module ParametersCoder
        def self.load(raw, model: Comfy::Model.default)
          return raw if raw.is_a?(Comfy::Runs::T2I::Parameters)
          return Comfy::Runs::T2I::Parameters.new(model: model) if raw.blank?

          json = raw.is_a?(String) ? JSON.parse(raw) : raw
          Comfy::Runs::T2I::Parameters.from_hash(json, model: model)
        end

        def self.dump(parameters)
          case parameters
          when Comfy::Runs::T2I::Parameters
            JSON.generate(parameters.to_h)
          when Hash
            JSON.generate(parameters)
          else
            raise ArgumentError, "cannot dump #{ parameters.class } as t2i parameters"
          end
        end

        # The fresh-record default: the default model's family voice
        # defaults over the fixed vocabulary defaults.
        def self.default
          Comfy::Runs::T2I::Parameters.new(model: Comfy::Model.default)
        end
      end
    end
  end
end
