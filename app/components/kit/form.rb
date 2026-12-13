# frozen_string_literal: true

module Components
  module Kit
    class Form < Base
      def initialize(spec:, values: {}, url: nil, last_seed: nil, fold_states: {})
        super()
        @spec = spec
        @values = values
        @url = url
        @last_seed = last_seed
        @fold_states = fold_states
      end

      def view_template
        form(class: 'kit-form', action: @url) do
          @spec.groups.each { |group| render_group(group) }
          render_submit if @url
        end
      end

      private

      def render_group(group)
        render Fold.new(label: group.label, open: @fold_states.fetch(group.label, group.open)) do
          group.knobs.each do |knob|
            render Knob.new(knob: knob, value: @values[knob.key], name: knob.key.to_s, last_seed: @last_seed)
          end
        end
      end

      # A form without a url renders no submit affordance — display-only by contract.
      def render_submit
        div(class: 'kit-form-actions') do
          button(class: 'kit-submit', type: 'submit') { 'Submit' }
        end
      end
    end
  end
end
