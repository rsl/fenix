# frozen_string_literal: true

module Components
  module Kit
    class Form < Base
      include Phlex::Rails::Helpers::FormAuthenticityToken

      def initialize(
        spec:,
        values: {},
        url: nil,
        last_seed: nil,
        fold_states: {},
        errors: {},
        scope: nil,
        reset_url: nil
      )
        super()
        @spec = spec
        @values = values
        @url = url
        @last_seed = last_seed
        @fold_states = fold_states
        @errors = errors
        @scope = scope
        @reset_url = reset_url
      end

      def view_template
        form(class: 'kit-form', action: @url, data: form_data) do
          if live?
            render_csrf_token
            render_knobs
            render_submit
          else
            render_knobs
          end
        end
      end

      private

      # A display-only form (standalone spec renders) has no url — no draft
      # wiring, no token, no submit. Live is the one fact, tested once here
      # and once in form_data.
      def live?
        @url.present?
      end

      def render_knobs
        @spec.groups.each { |group| render_group(group) }
      end

      # A live form carries the draft controller — unsubmitted edits debounce
      # to the session so a bare reload renders the visitor's values — and
      # the enter guard, because a field's Enter key never submits. The
      # action and draft target are the same url.
      def form_data
        return {} unless live?

        { controller: 'kit--draft kit--enter', kit__draft_url_value: @url }
      end

      # A live form carries its CSRF token — the raw form tag gets no token
      # for free, unlike form_with. Standalone renders (the specs) have no
      # view context and no session, so the guard reads as no token there;
      # every real render has both.
      # :reek:NilCheck
      def render_csrf_token
        return if view_context.nil?

        input(type: 'hidden', name: 'authenticity_token', value: form_authenticity_token, autocomplete: 'off')
      end

      def render_group(group)
        render Fold.new(
          label: group.label,
          open: @fold_states.fetch(fold_state_key(group), group.open),
          summary: group_summary(group),
          scope: @scope,
        ) do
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

      # The fold-state cookie is keyed the way the fold controller keys it —
      # `scope:label` for a scoped form, bare label standalone — so the
      # server's render agrees with the client's restore and reloads don't
      # flicker.
      def fold_state_key(group)
        @scope ? "#{ @scope }:#{ group.label }" : group.label
      end

      # The collapsed face's summary line: the group's declared summary
      # knobs, resolved values humanized, joined with a middot. A blank
      # seed reads "random" — the optional knob's honest blank state.
      def group_summary(group)
        return if group.summary.blank?

        group.summary.map { |key| summary_part(group, key) }.join(' · ')
      end

      def summary_part(group, key)
        knob = group.knobs.detect { |candidate| candidate.key == key }
        value = @values[key].presence || knob.default
        value = 'random' if value.blank? && knob.kind == :seed
        return trim_number(value) if knob.kind == :number

        Components::Kit::Knob.humanize(value)
      end

      # Numbers render bare: 1.0 is "1", 1.73 stays "1.73".
      def trim_number(value)
        number = Float(value)
        (number % 1).zero? ? number.to_i.to_s : number.to_s
      end

      # A form without a url renders no submit affordance — display-only by
      # contract. Reset rides the same form via formaction — the values post
      # along, the reset route ignores them and clears the mode's draft.
      def render_submit
        div(class: 'kit-form-actions') do
          button(class: 'kit-submit', type: 'submit') { 'Submit' }
          if @reset_url
            button(class: 'kit-reset', type: 'submit', formaction: @reset_url, formmethod: 'post') { 'Reset' }
          end
        end
      end
    end
  end
end
