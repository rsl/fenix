# frozen_string_literal: true

module Components
  module Kit
    # One loose-LoRA chip cell (the kit-binding contract, phase 7): an
    # active checkbox, the display name, an inline strength field with a
    # −/step/+ meter strip, and a confirm-gated × removal. The Stimulus
    # controller (kit--lora-cell) owns the meter paint, the row toggle's
    # dim state, and the gated remove; the markup carries the structure
    # and the field names the submit maps.
    class LoraChipCell < Base
      # :reek:BooleanParameter -- a chip row genuinely has or hasn't a
      # remove affordance; boolean is the honest type.
      def initialize(name:, display:, active:, strength:, removable: true)
        super()
        @name = name
        @display = display
        @active = active
        @strength = strength
        @removable = removable
      end

      def view_template
        div(
          class: "kit-lora-cell#{ ' is-off' unless @active }",
          data: {
            controller: 'kit--lora-cell',
            kit__lora_cell_name_value: @name,
          },
        ) do
          checkbox
          label(for: field_id(:active)) { @display }
          strength_field
          strength_meter
          remove_button if @removable
        end
      end

      private

      # The meter assembly: −, the ten-segment strip, + — one inline
      # cluster between the strength field and the remove.
      def strength_meter
        step_button(-0.05)
        meter_strip
        step_button(0.05)
      end

      def checkbox
        input(
          type: 'checkbox',
          name: lora_field(:active),
          id: field_id(:active),
          value: 'true',
          checked: @active,
          class: 'kit-lora-cell-active',
          aria: { label: "#{ @display } active" },
          data: {
            kit__lora_cell_target: 'active',
            action: 'change->kit--lora-cell#toggle',
          },
        )
      end

      def strength_field
        input(
          type: 'text',
          inputmode: 'decimal',
          name: lora_field(:strength),
          id: field_id(:strength),
          value: trim_strength,
          class: 'kit-lora-cell-strength',
          aria: { label: "#{ @display } strength" },
          data: {
            kit__lora_cell_target: 'value',
            action: 'input->kit--lora-cell#paint',
          },
        )
      end

      def step_button(delta)
        sign = delta.positive? ? '+' : '−'
        button(
          type: 'button',
          class: 'kit-lora-cell-step',
          title: "Strength #{ sign } 0.05",
          aria: { label: "#{ @display } strength #{ delta.positive? ? 'plus' : 'minus' }" },
          data: {
            kit__lora_cell_target: 'step',
            kit__lora_cell_step_value: delta,
            action: 'click->kit--lora-cell#step',
          },
        ) { sign }
      end

      def meter_strip
        span(class: 'kit-meter-strip', aria: { hidden: 'true' }) do
          10.times do |segment|
            span(
              class: "kit-meter-seg#{ ' is-lit' if @active && segment < lit_segments }",
              data: {
                kit__lora_cell_target: 'segment',
                action: 'click->kit--lora-cell#pick',
              },
            )
          end
        end
      end

      def remove_button
        button(
          type: 'button',
          class: 'kit-lora-cell-remove',
          title: 'Remove LoRA',
          aria: { label: "Remove #{ @display }" },
          data: { action: 'click->kit--lora-cell#remove' },
        ) { '×' }
      end

      def lora_field(suffix)
        "loras[#{ @name }][#{ suffix }]"
      end

      def field_id(suffix)
        "lora_#{ object_id.abs }_#{ suffix }"
      end

      def lit_segments
        (@strength * 10).round.clamp(0, 10)
      end

      # Numbers render bare — 1.0 is "1", 0.85 stays "0.85" — the kit
      # Form's summary trim, applied to the strength face.
      def trim_strength
        number = Float(@strength)
        (number % 1).zero? ? number.to_i.to_s : number.to_s
      end
    end
  end
end
