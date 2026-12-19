# The only JSON boundary for Comfy::Run::T2I#params. load accepts the raw
# value (JSON string from the database, or a Hash assigned in Ruby) and
# returns the Parameters Data — unknown keys, missing keys, and wrong
# types raise. dump emits the clean hash; nil deserializes to a fresh
# default rather than a nil param bag.
module Comfy
  class Run
    class T2I
      module ParametersCoder
        # The Krea2 preset keys the generic parameters carry.
        PRESET_KEYS = %i[cfg steps sampler_name scheduler_name shift].freeze

        # The fresh-record default: generic geometry plus the Krea2 preset's
        # sampling voice — one source of truth for the technical defaults
        # until a second model parameterizes the form spec.
        DEFAULT_PARAMETERS = Comfy::Run::T2I::Parameters.new(
          width: 1024,
          height: 1024,
          loras: [],
          **Comfy::DiffusionModel::Krea2.preset_values.slice(*PRESET_KEYS),
        )

        def self.load(raw)
          return default if raw.blank?

          json = raw.is_a?(String) ? JSON.parse(raw) : raw
          Comfy::Run::T2I::Parameters.from_hash(json)
        end

        def self.dump(parameters)
          case parameters
          when Comfy::Run::T2I::Parameters
            JSON.generate(parameters.to_h)
          when Hash
            JSON.generate(parameters)
          else
            raise ArgumentError, "cannot dump #{ parameters.class } as t2i parameters"
          end
        end

        def self.default
          DEFAULT_PARAMETERS
        end
      end
    end
  end
end
