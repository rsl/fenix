# frozen_string_literal: true

module Components
  module Kits
    # The clipboard chip: a one-button clipboard write whose cargo rides
    # a data value — no server round-trip. The controller owns the
    # "Copied" feedback beat.
    class CopyChip < Base
      def initialize(text:)
        super()
        @text = text
      end

      def view_template
        button(
          type: 'button',
          class: 'kit-copy-chip',
          data: {
            controller: 'kit--copy-chip',
            kit__copy_chip_text_value: @text,
            action: 'click->kit--copy-chip#copy',
          },
        ) { 'Copy' }
      end
    end
  end
end
