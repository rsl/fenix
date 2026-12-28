# frozen_string_literal: true

module Components
  module Kits
    # The toggle cell: one print-finishing stage — the stage's on/off
    # switch (hidden off field + checkbox, so an unchecked submit still
    # posts 'false'), a clickable title that flips it, and the stage's
    # knobs inline; the cell dims when off. The switch is the cell's own
    # markup, never Kits::Knob — the knob's blank-falls-to-default rule
    # would force an off toggle back on. The posted vocabulary is the
    # strings 'true'/'false'.
    class ToggleCell < Base
      def initialize(title:, name:, checked:)
        super()
        @title = title
        @name = name
        @checked = checked
      end

      def view_template(&block)
        div(class: cell_classes, data: { controller: 'kit--toggle-cell' }) do
          input(type: 'hidden', name: @name, value: 'false')
          div(class: 'kit-toggle-cell-stage') do
            input(
              type: 'checkbox',
              name: @name,
              id: "knob_#{ @name }",
              value: 'true',
              checked: @checked,
              class: 'kit-toggle-cell-box',
              data: { kit__toggle_cell_target: 'box' },
            )
            button(
              type: 'button',
              class: 'kit-toggle-cell-title',
              data: { action: 'kit--toggle-cell#toggle' },
            ) { @title }
          end
          div(class: 'kit-toggle-cell-knobs', &block)
        end
      end

      private

      def cell_classes = @checked ? 'kit-toggle-cell' : 'kit-toggle-cell is-off'
    end
  end
end
