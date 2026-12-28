# Comfy::Runs::T2I::Parameters is the frozen param bag behind the params
# jsonb: the composition's knob vocabulary (width/height), the model
# family's voice params, the structured lora chain and trigger phrases,
# and the fixed post-stage knobs. Unknown keys raise; missing keys
# resolve from the vocabulary defaults; every value is coerced by its
# knob kind. Attribute reads answer by param name (params.steps) over
# the frozen values.
module Comfy
  module Runs
    class T2I
      class Parameters
        include Comparable

        PRESETS = ['CineStill 800T', 'Vision3 subtle', 'B&W plate', 'Custom'].freeze

        # Structured params the generic stages read: the loose-lora chain
        # and the trigger phrases.
        STRUCTURED = { loras: :loras, triggers: :triggers }.freeze

        # The bag's vocabulary for one model: composition knobs, the
        # family's voice params (param-keyed), the structured params, and
        # the post-stage knobs.
        def self.vocabulary(model=Comfy::Model.default)
          vocabulary = {}
          [composition_knobs, voice_knobs(model), STRUCTURED, post_knobs].each do |part|
            part.each { |key, entry| add_entry(vocabulary, key, entry) }
          end
          vocabulary
        end

        def self.from_hash(hash, model: Comfy::Model.default)
          new(model: model, **hash.symbolize_keys)
        end

        # The posted chip's active flag — the form spec owns the posted
        # vocabulary.
        def self.lora_active?(state)
          Comfy::FormSpecs::LoRAState.active?(state)
        end

        # Each component knob seed becomes a Number knob carrying its
        # bounds, step and default — dimensions coerce to the seed's type.
        def self.composition_knobs
          Comfy::Compositions::T2I.components.values.each_with_object({}) do |component, knobs|
            component.knob_seeds.each { |key, seed| knobs[key] = seed_knob(key, seed) }
          end
        end
        private_class_method :composition_knobs

        def self.seed_knob(key, seed)
          FormSpecs::Knobs::Number.new(
            key: key,
            bounds: seed[:min]..seed[:max],
            step: seed[:step],
            default: seed[:default],
          )
        end
        private_class_method :seed_knob

        # The family's voice params, keyed by placeholder param name
        # (sampler → sampler_name where they differ).
        def self.voice_knobs(model)
          family = model.family
          params = family.voice_param_map
          family.voice_knob_specs.index_by { |knob| params.fetch(knob.key) }
        end
        private_class_method :voice_knobs

        def self.post_knobs
          Comfy::FormSpecs::T2I::POST_KNOBS.index_by(&:key)
        end
        private_class_method :post_knobs

        def self.add_entry(vocabulary, key, entry)
          raise ArgumentError, "duplicate parameter key #{ key.inspect }" if vocabulary.key?(key)

          vocabulary[key] = entry
        end
        private_class_method :add_entry

        def initialize(model: Comfy::Model.default, **attributes)
          @vocabulary = self.class.vocabulary(model)
          unknown = attributes.keys - @vocabulary.keys
          raise ArgumentError, "unknown parameter keys: #{ unknown.join(', ') }" if unknown.any?

          @values = @vocabulary.to_h do |key, entry|
            [key, coerce_entry(entry, attributes.fetch(key) { default_entry(entry) })]
          end
          @values.freeze
          freeze
        end

        def [](key) = @values[key.to_sym]

        def to_h = @values

        def <=>(other)
          to_h <=> other.to_h
        end

        # :reek:ManualDispatch -- the bag's attribute reads ARE its
        # vocabulary: params.steps reads the frozen values by name.
        def method_missing(name, *args)
          return @values[name] if @values.key?(name)

          super
        end

        # :reek:BooleanParameter -- respond_to_missing?'s signature is
        # Ruby's protocol.
        def respond_to_missing?(name, include_private=false)
          @values.key?(name) || super
        end

        private

        def default_entry(entry)
          entry.is_a?(Symbol) ? [] : entry.default
        end

        # :reek:NilCheck -- an optional knob's absent value is nil, passed
        # through uncoerced.
        def coerce_entry(entry, raw)
          return coerce_loras(raw || []) if entry == :loras
          return coerce_triggers(raw || []) if entry == :triggers
          return if raw.nil?

          entry.coerce(raw)
        end

        def coerce_loras(raw)
          raise ArgumentError, 'loras must be an array' unless raw.is_a?(Array)

          raw.map { |entry| coerce_lora_entry(entry) }.freeze
        end

        def coerce_lora_entry(entry)
          raise ArgumentError, "each lora entry must be a hash, got #{ entry.class }" unless entry.is_a?(Hash)

          # Stored JSON reads back string-keyed — from_hash's
          # symbolize_keys is shallow, so each entry normalizes here.
          state = entry.symbolize_keys
          unknown = state.keys - %i[name strength]
          raise ArgumentError, "unknown lora keys: #{ unknown.join(', ') }" if unknown.any?

          { name: String(state[:name]), strength: Float(state[:strength]) }.freeze
        end

        def coerce_triggers(raw)
          raise ArgumentError, 'triggers must be an array' unless raw.is_a?(Array)

          phrases = raw.map do |phrase|
            phrase = String(phrase)
            raise ArgumentError, 'trigger phrases cannot be blank' if phrase.strip.empty?

            phrase
          end
          phrases.freeze
        end
      end
    end
  end
end
