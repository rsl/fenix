# Frozen knob state for a t2i run — the closed shape behind the params
# jsonb. Unknown keys raise at construction; the coder enforces the same
# boundary against stored bytes (strict, both directions). loras is the
# loose-LoRA chain in run order — each entry a frozen {name:, strength:}
# pair, name a box lora path, strength the shared model/clip weight.
# triggers are the ON trigger phrases in display order, riding as a
# mechanical prefix on the positive prompt at dispatch.
module Comfy
  class Run
    class T2I
      class Parameters
        include Comparable

        attr_reader :width, :height, :cfg, :steps, :sampler_name, :scheduler_name, :shift, :loras, :triggers

        def self.members
          %i[width height cfg steps sampler_name scheduler_name shift loras triggers]
        end

        def self.from_hash(hash)
          hash = hash.symbolize_keys
          unknown = hash.keys - members
          raise ArgumentError, "unknown parameter keys: #{ unknown.join(', ') }" if unknown.any?

          new(**hash.slice(*members))
        end

        def self.coerce_loras(raw)
          raise ArgumentError, 'loras must be an array' unless raw.is_a?(Array)

          entries = raw.map { |entry| coerce_lora_entry(entry) }
          entries.freeze
        end

        def self.coerce_lora_entry(entry)
          raise ArgumentError, "each lora entry must be a hash, got #{ entry.class }" unless entry.is_a?(Hash)

          # Stored JSON reads back string-keyed — from_hash's
          # symbolize_keys is shallow, so each entry normalizes here.
          state = entry.symbolize_keys
          unknown = state.keys - %i[name strength]
          raise ArgumentError, "unknown lora keys: #{ unknown.join(', ') }" if unknown.any?

          { name: String(state[:name]), strength: Float(state[:strength]) }.freeze
        end

        def self.coerce_triggers(raw)
          raise ArgumentError, 'triggers must be an array' unless raw.is_a?(Array)

          phrases = raw.map do |phrase|
            phrase = String(phrase)
            raise ArgumentError, 'trigger phrases cannot be blank' if phrase.strip.empty?

            phrase
          end
          phrases.freeze
        end

        # :reek:ControlParameter -- nil is the stored-JSON absent-key state
        # (older rows, sliced hashes): coerced to the empty shape at the
        # boundary, never branched on afterward.
        # :reek:LongParameterList -- the closed params shape, one keyword
        # per member, each with its own coercion; a members.each loop would
        # hide the strictness this class exists to enforce.
        def initialize(width:, height:, cfg:, steps:, sampler_name:, scheduler_name:, shift:, loras: [], triggers: [])
          @width = Integer(width)
          @height = Integer(height)
          @cfg = Float(cfg)
          @steps = Integer(steps)
          @sampler_name = String(sampler_name)
          @scheduler_name = String(scheduler_name)
          @shift = Float(shift)
          @loras = self.class.coerce_loras(loras || [])
          @triggers = self.class.coerce_triggers(triggers || [])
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
            loras: loras,
            triggers: triggers,
          }
        end

        def <=>(other)
          to_h <=> other.to_h
        end
      end
    end
  end
end
