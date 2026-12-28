# A titled, ordered section of form knobs. Form groups render as Kits::Fold,
# open ones expanded by default; summary names the knobs whose resolved
# values compose the collapsed face's summary line.
module Comfy
  module FormSpecs
    class Group
      attr_reader :key, :label, :open, :knobs, :summary, :inline
      attr_accessor :list

      def initialize(key:, label:, open:, summary: nil, inline: false)
        @key = key
        @label = label
        @open = open
        @summary = summary
        @inline = inline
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
