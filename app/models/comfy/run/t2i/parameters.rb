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

        attr_reader :width, :height, :cfg, :steps, :sampler_name, :scheduler_name, :shift, :loras, :triggers,
          :sharpen_on, :sharpen_amount, :halation_on, :halation_preset, :halation_strength,
          :grain_on, :grain_weight, :dither_on, :dither_strength

        # The halation presets — the box's own select vocabulary
        # (/object_info, probed 2026-12-13); the form spec's options and
        # this coercion read the one list.
        PRESETS = ['CineStill 800T', 'Vision3 subtle', 'B&W plate', 'Custom'].freeze

        def self.members
          %i[
            width
            height
            cfg
            steps
            sampler_name
            scheduler_name
            shift
            loras
            triggers
            sharpen_on
            sharpen_amount
            halation_on
            halation_preset
            halation_strength
            grain_on
            grain_weight
            dither_on
            dither_strength
          ]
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

        # The stage toggles: strictly true/false at the boundary — booleans
        # pass, the kit's posted strings ('true' from the checked box,
        # 'false' from the hidden off field) map, anything else raises.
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

        def self.coerce_number(raw)
          Float(raw)
        end

        def self.coerce_preset(raw)
          value = String(raw)
          raise ArgumentError, "not a halation preset: #{ raw.inspect }" if PRESETS.exclude?(value)

          value
        end

        # :reek:ControlParameter -- nil is the stored-JSON absent-key state
        # (older rows, sliced hashes): coerced to the empty shape at the
        # boundary, never branched on afterward.
        # :reek:LongParameterList -- the closed params shape, one keyword
        # per member, each with its own coercion; a members.each loop would
        # hide the strictness this class exists to enforce.
        # :reek:BooleanParameter -- the stage toggles ARE booleans; wrapping
        # them in a state enum would dress up a two-valued fact.
        # :reek:DuplicateMethodCall and Metrics/AbcSize -- every member
        # takes its own coercion; one call per member is the strictness,
        # not a repetition to factor away.
        # rubocop:disable Metrics/AbcSize, Metrics/MethodLength -- same
        # why: the member list is the contract's size.
        def initialize(
          width:,
          height:,
          cfg:,
          steps:,
          sampler_name:,
          scheduler_name:,
          shift:,
          loras: [],
          triggers: [],
          sharpen_on: false,
          sharpen_amount: Comfy::Component::Sharpening::DEFAULT_AMOUNT,
          halation_on: false,
          halation_preset: Comfy::Component::Halation::DEFAULT_PRESET,
          halation_strength: Comfy::Component::Halation::DEFAULT_STRENGTH,
          grain_on: false,
          grain_weight: Comfy::Component::Grain::DEFAULT_WEIGHT,
          dither_on: false,
          dither_strength: Comfy::Component::Dither::DEFAULT_STRENGTH
        )
          coercions = self.class
          @width = Integer(width)
          @height = Integer(height)
          @cfg = Float(cfg)
          @steps = Integer(steps)
          @sampler_name = String(sampler_name)
          @scheduler_name = String(scheduler_name)
          @shift = Float(shift)
          @loras = coercions.coerce_loras(loras || [])
          @triggers = coercions.coerce_triggers(triggers || [])
          @sharpen_on = coercions.coerce_flag(sharpen_on)
          @sharpen_amount = coercions.coerce_number(sharpen_amount)
          @halation_on = coercions.coerce_flag(halation_on)
          @halation_preset = coercions.coerce_preset(halation_preset)
          @halation_strength = coercions.coerce_number(halation_strength)
          @grain_on = coercions.coerce_flag(grain_on)
          @grain_weight = coercions.coerce_number(grain_weight)
          @dither_on = coercions.coerce_flag(dither_on)
          @dither_strength = coercions.coerce_number(dither_strength)
          freeze
        end
        # rubocop:enable Metrics/AbcSize, Metrics/MethodLength

        def to_h
          self.class.members.index_with { |member| public_send(member) }
        end

        def <=>(other)
          to_h <=> other.to_h
        end
      end
    end
  end
end
