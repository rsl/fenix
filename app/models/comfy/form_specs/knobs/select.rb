# The select knob: one choice from a closed option list, with a default.
module Comfy
  module FormSpecs
    module Knobs
      class Select < Knob
        attr_reader :options, :default, :labels

        def self.kind = :select

        def initialize(key:, options:, default:, optional: false, half: false, labels: nil)
          super(key: key, optional: optional, half: half)
          @options = options
          @default = default
          @labels = labels&.transform_keys(&:to_s)
          fail_with 'options must be a non-empty array' if options.blank?
          fail_with 'default must be one of the options' if options.exclude?(default)
          fail_with 'labels must name declared options' if unknown_label?(@labels)
          freeze
        end

        # The option's display label: the spec's declared map when it
        # carries one ("DPM++ 2M", "Karras"), the humanized key otherwise
        # — the form and the read-side facts share this one lookup.
        def label_for(value)
          @labels&.fetch(value.to_s, nil) || Knob.humanize(value)
        end

        def validation_error(raw)
          value = resolve(raw)
          return if options.map(&:to_s).include?(value.to_s)

          'is not a valid choice'
        end

        def coerce(raw) = String(raw)

        private

        def unknown_label?(labels)
          return false if labels.blank?

          (labels.keys - options.map(&:to_s)).any?
        end
      end
    end
  end
end
