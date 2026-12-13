# frozen_string_literal: true

module Components
  module Kit
    class Form < Base
      include Phlex::Rails::Helpers::FormAuthenticityToken

      def initialize(spec:, values: {}, url: nil, last_seed: nil, fold_states: {}, errors: {})
        super()
        @spec = spec
        @values = values
        @url = url
        @last_seed = last_seed
        @fold_states = fold_states
        @errors = errors
      end

      def view_template
        form(class: 'kit-form', action: @url) do
          render_csrf_token if @url
          @spec.groups.each { |group| render_group(group) }
          render_submit if @url
        end
      end

      private

      # A live form carries its CSRF token — the raw form tag gets no token
      # for free, unlike form_with. Standalone renders (the specs) have no
      # view context and no session, so the guard reads as no token there;
      # every real render has both.
      # The guard is the contract: no view context (standalone spec renders),
      # no token. Every real render has a session.
      # :reek:NilCheck
      def render_csrf_token
        return if view_context.nil?

        input(type: 'hidden', name: 'authenticity_token', value: form_authenticity_token, autocomplete: 'off')
      end

      def render_group(group)
        render Fold.new(label: group.label, open: @fold_states.fetch(group.label, group.open)) do
          group.knobs.each do |knob|
            render Knob.new(
              knob: knob,
              value: @values[knob.key],
              name: knob.key.to_s,
              last_seed: @last_seed,
              error: @errors[knob.key],
            )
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
