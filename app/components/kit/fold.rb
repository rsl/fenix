# frozen_string_literal: true

module Components
  module Kit
    class Fold < Base
      def initialize(label:, open: false)
        super()
        @label = label
        @open = open
      end

      def view_template(&block)
        section(class: 'kit-fold', data: { controller: 'kit--fold' }) do
          render_trigger
          render_content(&block)
        end
      end

      private

      def render_trigger
        button(
          class: 'kit-fold-trigger',
          type: 'button',
          aria: { expanded: @open.to_s },
          data: {
            action: 'kit--fold#toggle',
            kit__fold_target: 'trigger',
          },
        ) do
          span(class: 'kit-fold-caret', aria: { hidden: 'true' })
          plain(@label)
        end
      end

      def render_content(&block)
        div(
          class: 'kit-fold-content',
          hidden: !@open,
          data: { kit__fold_target: 'content' },
          &block
        )
      end
    end
  end
end
