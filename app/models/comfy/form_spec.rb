# Comfy::FormSpec declares, per composition, what the run form shows and
# collects: ordered groups of knobs, each knob one kind from a closed
# vocabulary. Presentation only — Kit::Form is the only consumer. Unknown
# kinds and duplicate keys raise at definition.
# :reek:DataClump -- (key, **attributes) is the DSL's knob-declaration
# signature, structural across the kind methods; a struct would dress up
# the vocabulary, not simplify it.
module Comfy
  class FormSpec
    attr_reader :groups

    def self.define(&block)
      spec = new
      spec.instance_eval(&block)
      spec.validate
      spec.freeze
    end

    def initialize
      @groups = []
    end

    # inline: the group skips the fold flow and rides the submit row —
    # Kit::Form renders its knobs inside the form-actions bar (the batch
    # count's home), still part of the same vocabulary, permit, and
    # validation as every other knob.
    def group(key, label:, open: false, summary: nil, inline: false, &block)
      group = Group.new(key: key, label: label, open: open, summary: summary, inline: inline)
      groups << group
      @current = group
      block.call
      @current = nil
      nil
    end

    def text(key, **attributes)
      current.add(Knob::Text.new(key: key, **attributes))
    end

    def number(key, **attributes)
      current.add(Knob::Number.new(key: key, **attributes))
    end

    def select(key, **attributes)
      current.add(Knob::Select.new(key: key, **attributes))
    end

    def seed(key)
      current.add(Knob::Seed.new(key: key))
    end

    def toggle(key, **attributes)
      current.add(Knob::Toggle.new(key: key, **attributes))
    end

    # A list-typed group body — not a knob, a structured collection the
    # kit renders with its own piece (the loose-LoRA chip list is the
    # consumer). Closed vocabulary: unknown list kinds raise.
    def list(kind)
      raise ArgumentError, "unknown list kind #{ kind.inspect }" unless kind == :loras

      current.list = kind
    end

    def find(key)
      groups.flat_map(&:knobs).detect { |knob| knob.key == key }
    end

    def validate
      keys = groups.flat_map(&:knobs).map(&:key)
      duplicates = keys.tally.select { |_key, count| count > 1 }.keys
      raise ArgumentError, "duplicate knob keys: #{ duplicates.join(', ') }" if duplicates.any?
    end

    def freeze
      groups.each(&:freeze)
      super
    end

    private

    def current
      @current || raise(ArgumentError, 'knobs must be declared inside a group')
    end
  end
end
