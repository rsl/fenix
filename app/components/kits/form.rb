# frozen_string_literal: true

module Components
  module Kits
    class Form < Base
      # The closed prop contract: every prop the t2i page needs, keyword
      # per line — an options object would trade named props for a nested
      # hash every call site destructures. Assignment is one prop each,
      # so the method's length IS the contract's size.
      # :reek:LongParameterList -- the closed prop contract, keyword per
      # prop; an options object just moves the names into a nested hash.
      # rubocop:disable-next Metrics/MethodLength -- the closed prop
      # contract, one keyword per line; the length IS the contract's size.
      def initialize(
        spec:,
        values: {},
        url: nil,
        last_seed: nil,
        fold_states: {},
        errors: {},
        scope: nil,
        reset_url: nil,
        lora_options: [],
        lora_words: {},
        hidden_knobs: [],
        draft: true,
        submit_label: 'Submit',
        method: nil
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
        @lora_options = lora_options
        @lora_words = lora_words
        @hidden_knobs = hidden_knobs.map(&:to_sym)
        @draft = draft
        @submit_label = submit_label
        @method = method
      end

      def view_template
        # method: :post — a bare form tag gets no verb for free (unlike
        # form_with); without it the browser submits GET and the submit
        # never reaches the create route (hit live 2026-12-13).
        form(method: 'post', class: 'kit-form', action: @url, data: form_data) do
          if live?
            render_csrf_token
            render_method_override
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

      # A live form carries the draft controller — unsubmitted edits debounce
      # to the session so a bare reload renders the visitor's values — and
      # the enter guard, because a field's Enter key never submits. The
      # action and draft target are the same url. A form whose spec declares
      # a model knob adds the kit--model controller: the model select
      # navigates instead of drafting, and the server applies the switch on
      # the GET. A non-drafting form (catalog edits, one-button actions)
      # carries no controllers at all.
      def form_data
        return {} unless live? && @draft

        controllers = ['kit--draft', 'kit--enter']
        controllers << 'kit--model' if model_knob?
        { controller: controllers.join(' '), kit__draft_url_value: @url }
      end

      # The model knob's controller follows the vocabulary: the spec's own
      # declaration is the switch's source — no prop, no second truth.
      def model_knob?
        @spec.groups.flat_map(&:knobs).any? { |knob| knob.key == :model }
      end

      # The method override rides right after the CSRF token: a raw form tag
      # posts only POST, so PATCH routes carry the hidden `_method` field.
      def render_method_override
        return unless @method

        input(type: 'hidden', name: '_method', value: @method)
      end

      def render_knobs
        @spec.groups.each { |group| render_group(group) unless group.inline }
      end

      def render_group(group)
        render Fold.new(
          label: group.label,
          open: @fold_states.fetch(fold_state_key(group), group.open),
          summary: group_summary(group),
          scope: @scope,
        ) do
          if group.list
            render_list(group)
          else
            render_group_knobs(group)
          end
        end
      end

      # A scalar group's body: one Knob per declared knob, in spec order —
      # except toggle knobs, which open a ToggleCell: the toggle plus the
      # knobs that follow it render inside the cell until the next toggle.
      # The spec's knob order IS the cell structure; groups without
      # toggles render exactly as before.
      def render_group_knobs(group)
        cells(group.knobs).each do |cell|
          if cell[:toggle]
            render_cell(cell)
          else
            cell[:knobs].each { |knob| render_knob(knob) }
          end
        end
      end

      # The chunking: a toggle opens a cell and gathers followers; before
      # the first toggle (and after each cell closes), plain knobs stand
      # alone. The toggle knob rides inside its own chunk's list; the
      # cell skips it.
      # :reek:NilCheck -- chunks.last[:toggle] IS the "is this a cell"
      # fact: nil means a plain chunk, a knob means a toggle cell.
      def cells(knobs)
        knobs.each_with_object([]) do |knob, chunks|
          if knob.kind == :toggle
            chunks << { toggle: knob, knobs: [] }
          elsif chunks.empty? || chunks.last[:toggle].nil?
            chunks << { toggle: nil, knobs: [] }
          end
          chunks.last[:knobs] << knob
        end
      end

      def render_cell(cell)
        toggle = cell.fetch(:toggle)

        render ToggleCell.new(
          title: toggle.label,
          name: toggle.key.to_s,
          checked: cell_checked?(toggle),
        ) do
          cell[:knobs].each { |knob| render_knob(knob) unless knob == toggle }
        end
      end

      # A hidden knob never renders — the page hides knobs a model doesn't
      # consume. Filtering here leaves cell chunking unchanged.
      def render_knob(knob)
        key = knob.key
        return if @hidden_knobs.include?(key)

        render Knob.new(
          knob: knob,
          value: @values[key],
          name: key.to_s,
          last_seed: @last_seed,
          error: @errors[key],
        )
      end

      # The toggle's checked state: the posted value maps strictly — an
      # absent value takes the spec default. The values hash arrives both
      # ways (symbolized from a bounce re-render, string-keyed from the
      # session draft), so the lookup tries the key both shapes; nil is
      # the absence fact, not a value. Strings 'true'/'false' are the
      # posted vocabulary; booleans pass through.
      # :reek:NilCheck -- nil is the absence fact driving the fallback.
      def cell_checked?(toggle)
        raw = @values[toggle.key]
        raw = @values[toggle.key.to_s] if raw.nil?
        raw.nil? ? toggle.default : raw.to_s == 'true'
      end

      # A list-typed group's body is the kit piece for its kind — the
      # loose-LoRA chip list is the one consumer. Values arrive string-
      # keyed from the session draft; the piece normalizes.
      def render_list(group)
        raise ArgumentError, "no kit piece for list #{ group.list.inspect }" unless group.list == :loras

        render LoRAList.new(
          entries: lora_entries,
          options: @lora_options,
          words: @lora_words,
          on_phrases: Array(@values[:triggers]).map(&:to_s),
          errors: Array(@errors[:loras]),
        )
      end

      # The posted shape is loras[NAME][active/strength]; a draft round-
      # trip through the session stringifies every key. Normalize to
      # {name:, active:, strength:} in posted order — the run order. A
      # bad strength falls back to the default per entry, never dropping
      # the whole chip list on a bounce.
      def lora_entries
        @values[:loras].to_h.map do |name, state|
          state = state.to_h.symbolize_keys
          {
            name: name,
            active: Comfy::FormSpecs::LoRAState.active?(state),
            strength: lora_strength(state[:strength]),
          }
        end
      end

      def lora_strength(raw)
        Float(raw.presence || 1.0)
      rescue ArgumentError, TypeError
        1.0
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
        value = knob.resolve(@values[key])
        value = 'random' if value.blank? && knob.kind == :seed
        return trim_number(value) if knob.kind == :number

        Comfy::FormSpecs::Knob.humanize(value)
      end

      # A form without a url renders no submit affordance — display-only by
      # contract. Reset rides the same form via formaction — the values post
      # along, the reset route ignores them and clears the mode's draft.
      # Inline groups ride here too: their knobs stand beside the buttons,
      # compact, instead of in a fold.
      def render_submit
        div(class: 'kit-form-actions') do
          render_inline_groups
          button(class: 'kit-submit', type: 'submit') { @submit_label }
          if @reset_url
            button(class: 'kit-reset', type: 'submit', formaction: @reset_url, formmethod: 'post') { 'Reset' }
          end
        end
      end

      # Inline groups' knobs stand beside the buttons — the batch count's
      # home — compact, not in a fold.
      def render_inline_groups
        @spec.groups.select(&:inline).each do |group|
          div(class: 'kit-form-inline-group') do
            group.knobs.each { |knob| render_knob(knob) }
          end
        end
      end
    end
  end
end
