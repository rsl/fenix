# Comfy::FormSpec declares, per composition, what the run form shows and
# collects: ordered groups of knobs, each knob one kind from a closed
# vocabulary. Presentation only — Kits::Form is the only consumer. Unknown
# kinds and duplicate keys raise at definition.
# :reek:DataClump -- (key, **attributes) is the DSL's knob-declaration
# signature, structural across the kind methods; a struct would dress up
# the vocabulary, not simplify it.
module Comfy
  class FormSpec
    attr_reader :groups

    def self.define(&block)
      spec = new
      spec.instance_eval(&block) if block
      spec.validate
      spec.freeze
    end

    def initialize
      @groups = []
    end

    # inline: the group skips the fold flow and rides the submit row —
    # Kits::Form renders its knobs inside the form-actions bar (the batch
    # count's home), still part of the same vocabulary, permit, and
    # validation as every other knob.
    def group(key, label:, open: false, summary: nil, inline: false, &block)
      group = FormSpecs::Group.new(key: key, label: label, open: open, summary: summary, inline: inline)
      groups << group
      @current = group
      block.call
      @current = nil
      nil
    end

    def text(key, **attributes)
      current.add(FormSpecs::Knobs::Text.new(key: key, **attributes))
    end

    def number(key, **attributes)
      current.add(FormSpecs::Knobs::Number.new(key: key, **attributes))
    end

    def select(key, **attributes)
      current.add(FormSpecs::Knobs::Select.new(key: key, **attributes))
    end

    def seed(key)
      current.add(FormSpecs::Knobs::Seed.new(key: key))
    end

    def toggle(key, **attributes)
      current.add(FormSpecs::Knobs::Toggle.new(key: key, **attributes))
    end

    # A pre-built knob (a family's voice declaration built through the
    # kind registry) joins the current group as-is.
    def add_knob(knob)
      current.add(knob)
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

    def knob_keys
      groups.flat_map(&:knobs).map(&:key)
    end

    def validate
      duplicates = knob_keys.tally.select { |_key, count| count > 1 }.keys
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
