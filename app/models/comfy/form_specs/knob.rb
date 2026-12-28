# A form knob: one field the form shows and collects. Kind classes under
# Knob own their attributes and enforce them at definition time; the kind
# registry is the closed vocabulary Kits::Knob renders from.
module Comfy
  module FormSpecs
    class Knob
      attr_reader :key, :optional, :half

      delegate :kind, to: :class

      def self.registry
        { text: Knobs::Text, number: Knobs::Number, select: Knobs::Select, seed: Knobs::Seed, toggle: Knobs::Toggle }
      end

      def self.kind
        raise NotImplementedError, "#{ name } does not declare its kind"
      end

      # The vocabulary key's display form — "natural_language" reads
      # "Natural language". Shared by knob labels, select fallback labels,
      # the form summary, and the read-side facts.
      def self.humanize(value) = value.to_s.tr('_', ' ').capitalize

      def initialize(key:, optional: false, half: false)
        @key = key
        @optional = optional
        @half = half
      end

      def label = self.class.humanize(key)

      # Kinds with a default override this; text and seed carry none.
      def default = nil

      # The blank-falls-to-default rule: an absent value takes the knob's
      # declared default.
      def resolve(value)
        value.presence || default
      end

      # Each kind owns its posted-value validation: a tampered value lands
      # as a form-keyed error message, nil when the value is acceptable.
      def validation_error(_raw) = nil

      # The stored param coercion — by kind: numbers keep their default's
      # numeric type, selects and text stringify, toggles map the flag
      # vocabulary.
      def coerce(raw) = raw

      private

      def fail_with(detail)
        raise ArgumentError, "#{ kind } knob #{ key.inspect }: #{ detail }"
      end
    end
  end
end
