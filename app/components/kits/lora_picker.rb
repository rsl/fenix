# frozen_string_literal: true

module Components
  module Kits
    # The add-LoRA picker: the trigger button and the modal sheet it
    # opens. The controller fetches the panel fragment (LoRAPickerPanel)
    # from the app's picker endpoint on open and on folder pick — the
    # server renders the sidebar and wall, the client only swaps the
    # fetched fragment in. Taps add and remove LoRAs live to the form's
    # list; the sheet stays open for a multi-add pass.
    class LoRAPicker < Base
      def view_template
        div(class: 'kit-lora-picker', data: { controller: 'kit--lora-picker' }) do
          button(
            type: 'button',
            class: 'kit-lora-picker-trigger',
            data: { action: 'click->kit--lora-picker#open' },
          ) { 'Add LoRAs' }
          # Phlex's bare tag takes the element name as a symbol — the
          # TagBuilder-style tag.dialog isn't available here (see RunRail).
          # rubocop:disable-next Rails/ContentTag -- Phlex tag, not TagBuilder
          tag(
            :dialog,
            class: 'kit-lora-picker-dialog',
            data: {
              kit__lora_picker_target: 'dialog',
              action: 'click->kit--lora-picker#maybeClose',
            },
          ) do
            # The controller fills the sheet from the panel fragment.
          end
        end
      end
    end
  end
end
