# A form knob: one field the form shows and collects. Kind classes under
# Knob own their attributes and enforce them at definition time; the kind
# registry is the closed vocabulary Kit::Knob renders from.
module Comfy
  class FormSpec
    class Knob
      attr_reader :key, :optional, :half

      delegate :kind, to: :class

      def self.registry
        { text: Text, number: Number, select: Select, seed: Seed, toggle: Toggle }
      end

      def self.kind
        raise NotImplementedError, "#{ name } does not declare its kind"
      end

      def initialize(key:, optional: false, half: false)
        @key = key
        @optional = optional
        @half = half
      end

      def label = key.to_s.tr('_', ' ').capitalize

      private

      def fail_with(detail)
        raise ArgumentError, "#{ kind } knob #{ key.inspect }: #{ detail }"
      end
    end
  end
end
