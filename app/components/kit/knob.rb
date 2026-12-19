# frozen_string_literal: true

module Components
  module Kit
    class Knob < Base
      def self.humanize(value) = value.to_s.tr('_', ' ').capitalize

      def initialize(knob:, value:, name:, last_seed: nil, error: nil)
        super()
        @knob = knob
        @value = value
        @name = name
        @last_seed = last_seed
        @error = error
      end

      def view_template
        div(class: knob_classes) do
          render_label
          render_control
          p(class: 'kit-knob-error') { @error } if @error
        end
      end

      private

      def render_label
        label(for: field_id, class: 'kit-knob-label') do
          plain(@knob.label)
          span(class: 'kit-knob-optional') { 'optional' } if @knob.optional
        end
      end

      def field_id = "knob_#{ @knob.key }"

      def knob_classes = @knob.half ? 'kit-knob kit-knob-half' : 'kit-knob'

      # rubocop:disable-next Metrics/MethodLength -- one arm per knob kind; the vocabulary is the method's size.
      def render_control
        case @knob.kind
        when :text
          render_text
        when :number
          render_number
        when :select
          render_select
        when :seed
          render_seed
        else
          raise ArgumentError, "unknown knob kind: #{ @knob.kind.inspect }"
        end
      end

      def render_text
        if @knob.rows
          textarea(name: @name, id: field_id, rows: @knob.rows, class: 'kit-textarea') { @value.to_s }
        else
          input(type: 'text', name: @name, id: field_id, value: @value.to_s, class: 'kit-input')
        end
      end

      def render_number
        input(
          type: 'number',
          name: @name,
          id: field_id,
          value: resolved_value,
          min: @knob.bounds.min,
          max: @knob.bounds.max,
          step: @knob.step,
          class: 'kit-input',
        )
      end

      def render_select
        select(name: @name, id: field_id, class: 'kit-select') do
          @knob.options.each do |option|
            option(value: option.to_s, selected: option.to_s == resolved_value.to_s) { self.class.humanize(option) }
          end
        end
      end

      # The seed: a non-steppable numeric field (blank means "generate at
      # submit") with chimera's inset actions — the die, clear, and
      # reuse-last (only when a last seed exists). Random holds the leftmost
      # slot so it never jumps as reuse-last comes and goes at the right.
      def render_seed
        div(class: 'kit-knob-actions', data: { controller: 'kit--seed' }) do
          input(
            type: 'text',
            name: @name,
            id: field_id,
            value: @value,
            inputmode: 'numeric',
            autocomplete: 'off',
            placeholder: 'Leave blank for random',
            class: 'kit-input',
            data: { kit__seed_target: 'value' },
          )
          render_random
          render_clear
          render_reuse if @last_seed
        end
      end

      def render_random
        button(
          type: 'button',
          title: 'Roll a fresh seed',
          aria: { label: 'Roll a fresh seed' },
          class: 'kit-knob-action',
          data: { action: 'kit--seed#random' },
        ) do
          render_die_icon
        end
      end

      # SVG children render through the block's yielded Phlex::SVG instance —
      # bare element calls don't resolve on the component.
      def render_die_icon
        svg(
          viewBox: '0 0 16 16',
          class: 'kit-knob-action-icon',
          fill: 'currentColor',
          aria: { hidden: 'true' },
        ) do |icon|
          icon.circle(cx: '4.2', cy: '4.2', r: '1.5')
          icon.circle(cx: '11.8', cy: '4.2', r: '1.5')
          icon.circle(cx: '8', cy: '8', r: '1.5')
          icon.circle(cx: '4.2', cy: '11.8', r: '1.5')
          icon.circle(cx: '11.8', cy: '11.8', r: '1.5')
        end
      end

      def render_clear
        button(
          type: 'button',
          title: 'Clear the seed',
          aria: { label: 'Clear the seed' },
          class: 'kit-knob-action',
          data: { action: 'kit--seed#clear' },
        ) do
          render_clear_icon
        end
      end

      def render_clear_icon
        svg(
          viewBox: '0 0 16 16',
          class: 'kit-knob-action-icon',
          fill: 'none',
          stroke: 'currentColor',
          stroke_width: '1.6',
          aria: { hidden: 'true' },
        ) do |icon|
          icon.path(d: 'M4 4 L12 12 M12 4 L4 12')
        end
      end

      def render_reuse
        button(
          type: 'button',
          title: 'Reuse the last seed',
          aria: { label: 'Reuse the last seed' },
          class: 'kit-knob-action',
          data: {
            action: 'kit--seed#reuse',
            kit__seed_last_value: @last_seed.to_s,
          },
        ) do
          render_reuse_icon
        end
      end

      def render_reuse_icon
        svg(
          viewBox: '0 0 16 16',
          class: 'kit-knob-action-icon',
          fill: 'none',
          stroke: 'currentColor',
          stroke_width: '1.6',
          aria: { hidden: 'true' },
        ) do |icon|
          icon.path(d: 'M7.25 3.5 4.25 6.5l3 3')
          icon.path(d: 'M4.25 6.5h6a2.75 2.75 0 0 1 0 5.5H7')
        end
      end

      # Blank values fall back to the knob default for number and select; a
      # cleared field shows the default rather than an empty control. The seed
      # renders its raw value — blank stays blank.
      def resolved_value = @value.presence || @knob.default
    end
  end
end
