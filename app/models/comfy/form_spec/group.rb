# A titled, ordered section of form knobs. Form groups render as Kit::Fold,
# open ones expanded by default.
module Comfy
  class FormSpec
    class Group
      attr_reader :key, :label, :open, :knobs

      def initialize(key:, label:, open:)
        @key = key
        @label = label
        @open = open
        @knobs = []
      end

      def add(knob)
        knobs << knob
      end

      def freeze
        knobs.freeze
        super
      end
    end
  end
end
