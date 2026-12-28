# frozen_string_literal: true

module Components
  module Kits
    class Fold < Base
      def initialize(label:, open: false, summary: nil, scope: nil)
        super()
        @label = label
        @open = open
        @summary = summary
        @scope = scope
      end

      def view_template(&block)
        section(class: 'kit-fold', data: section_data) do
          render_trigger
          render_content(&block)
        end
      end

      private

      # The scope tells the fold controller which form owns this fold —
      # persisted fold keys are scoped per form, so labels only need to be
      # stable within one form.
      def section_data
        data = { controller: 'kit--fold' }
        data[:kit__fold_scope] = @scope if @scope
        data
      end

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
          span(class: 'kit-fold-summary') { @summary } if @summary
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
