# Comfy::Bindings::Drift diffs the Comfy::Nodes bindings against the box's
# /object_info. Pure: bindings in, findings out, no I/O — the rake task
# owns the fetch and the file. Findings come in four categories: ghost
# class_type, slot drift, optional slots our binding binds (informational),
# and bindings that connect nothing. /object_info keys are strings, so
# bound slot names are compared as strings.
module Comfy
  module Bindings
    class Drift
      HEADERS = {
        ghost_class_type: 'Ghost class types',
        slot_drift: 'Slot drift',
        optional_slot: 'Optional slots bound by us (informational)',
        empty_binding: 'Bindings that connect nothing',
      }.freeze

      CLEAN_REPORT = "No drift. Bindings match /object_info.\n"

      def self.call(bindings, object_info)
        new(bindings, object_info).findings
      end

      def self.report(findings)
        return CLEAN_REPORT if findings.empty?

        sections = findings.group_by { |finding| finding[:category] }.sort.map do |category, group|
          section(category, group)
        end

        sections.join("\n")
      end

      def self.section(category, group)
        lines = group.map { |finding| "- #{ finding[:binding] }: #{ finding[:detail] }" }

        "#{ HEADERS.fetch(category) }\n#{ lines.join("\n") }\n"
      end

      def initialize(bindings, object_info)
        @bindings = bindings
        @object_info = object_info
      end

      def findings
        @bindings.sort_by(&:name).flat_map { |binding| per_binding(binding) }.compact
      end

      private

      def per_binding(binding)
        [
          ghost(binding),
          slot_drift(binding),
        ] + optional_slots(binding) + [
          empty_binding(binding),
        ]
      end

      def ghost(binding)
        return if @object_info.key?(binding.class_type)

        {
          category: :ghost_class_type,
          binding: binding.name,
          detail: "class_type #{ binding.class_type } is not in /object_info",
        }
      end

      def slot_drift(binding)
        entry = @object_info[binding.class_type]
        return unless entry

        missing = (declared_slots(entry) - bound_slots(binding)).sort
        extra = (bound_slots(binding) - declared_slots(entry)).sort
        return if missing.empty? && extra.empty?

        {
          category: :slot_drift,
          binding: binding.name,
          detail: "slots missing from binding: #{ missing.inspect }; slots not in /object_info: #{ extra.inspect }",
        }
      end

      def optional_slots(binding)
        entry = @object_info[binding.class_type]
        return [] unless entry

        (bound_slots(binding) & optional_slots_of(entry)).sort.map do |slot|
          {
            category: :optional_slot,
            binding: binding.name,
            detail: "slot #{ slot } is optional in /object_info but bound",
          }
        end
      end

      def empty_binding(binding)
        return unless binding.inputs.empty? && binding.widgets.empty? && binding.outputs.empty?

        {
          category: :empty_binding,
          binding: binding.name,
          detail: 'binds no inputs, widgets, or outputs',
        }
      end

      def declared_slots(entry)
        (required_slots(entry) + optional_slots_of(entry)).uniq
      end

      def required_slots(entry)
        entry.dig('input', 'required')&.keys || []
      end

      def optional_slots_of(entry)
        entry.dig('input', 'optional')&.keys || []
      end

      def bound_slots(binding)
        (binding.inputs + binding.widgets).map(&:to_s)
      end
    end
  end
end
