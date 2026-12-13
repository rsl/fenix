# A t2i run: owns the idea (base prompt), expansion toggles, and its
# params shape. Lifecycle and shared columns live on Comfy::Run.
module Comfy
  class Run
    class T2I < ::Comfy::Run
      # The form vocabulary — the keys the t2i form posts, in spec order.
      FORM_KEYS = %i[model idea expander depth aspect resolution seed steps sampler scheduler shift cfg].freeze

      # Errors keyed for the form: columns that carry a form key by another
      # name (base_prompt is the idea knob) translate; everything else
      # already names its knob.
      FORM_KEY_FOR_ATTRIBUTE = { base_prompt: :idea }.freeze

      serialize :params, coder: Comfy::Run::T2I::ParametersCoder

      validates :base_prompt, presence: true, on: :submit
      # No default: the visitor's model choice is stored as submitted —
      # a submit without one bounces.
      validates :model, presence: true, on: :submit
      # A pinned seed is caller-supplied text; the record refuses anything
      # that isn't a non-negative integer, blank meaning generate at submit.
      validates :seed,
        allow_blank: true,
        format: { with: /\A\d+\z/, message: 'must be a non-negative integer' },
        on: :submit

      # The entry point: an idea becomes a queued run. A blank idea
      # bounces; the seed is generated at submit and stored on the
      # record — the record always knows what it used — unless the
      # caller pins one. Enqueue rides the create commit: the web
      # process only enqueues, the jobs process dispatches.
      def self.submit!(idea:, seed: nil, params: ParametersCoder.default, expander_class: nil, expander_depth: nil)
        seed ||= generate_seed
        new(
          base_prompt: idea,
          params: params,
          seed: seed,
          expander_class: expander_class,
          expander_depth: expander_depth,
        ).tap { |run| run.save!(context: :submit) }
      end

      # The dispatch job rides the create commit — one enqueue point for
      # both submit seams. The jobs process owns everything after this.
      after_create_commit -> { Comfy::RunJob.perform_later(self) }

      # The form seam: the form spec's keys (idea, expander, depth, aspect,
      # resolution, seed) become a submitted run. Select values check
      # against the spec's options — a tampered value lands as a form-keyed
      # error, not a crash — and dimensions derive through Dimensions, the
      # single computation. Unknown keys raise: the form is a closed
      # vocabulary, anything else is a programming error. Invalid submits
      # raise RecordInvalid; form_error_messages translates a bounced
      # record's errors back onto form keys for re-display.
      def self.submit_from_form!(form_params)
        values = form_values(form_params)
        run = new(
          model: values[:model],
          base_prompt: values[:idea],
          seed: values[:seed].presence || generate_seed,
          params: form_parameters(values),
          expander_class: values[:expander] == 'none' ? nil : values[:expander],
          expander_depth: values[:depth],
        )
        validate_form_selections!(run, values)
        run.save!(context: :submit)
        run
      end

      def self.form_error_messages(record)
        messages = record.errors.attribute_names.index_with { |attribute| record.errors[attribute].to_sentence }
        messages.transform_keys { |attribute| FORM_KEY_FOR_ATTRIBUTE.fetch(attribute, attribute) }.symbolize_keys
      end

      def self.generate_seed
        SecureRandom.random_number(2**64).to_s
      end

      def self.form_values(form_params)
        values = form_params.to_h.symbolize_keys
        unknown = values.keys - FORM_KEYS
        raise ArgumentError, "unknown form keys: #{ unknown.join(', ') }" if unknown.any?

        values.slice(*FORM_KEYS)
      end

      # Every select knob must carry one of its declared options; blank
      # falls to the knob's default, matching the kit's own blank handling.
      def self.validate_form_selections!(run, values)
        FormSpec::T2I.groups.flat_map(&:knobs).each { |knob| validate_form_selection(run, values, knob) }
        raise ActiveRecord::RecordInvalid, run if run.errors.any?
      end

      # Dimensions derive from the aspect and resolution knobs — the same
      # computation the record stores — and the sampler tail resolves blank
      # values to the spec defaults, which derive from the Krea2 preset.
      def self.form_parameters(values)
        resolved = ->(key) { values[key].presence || FormSpec::T2I.find(key).default }
        width, height = Dimensions.call(resolved.call(:aspect), resolved.call(:resolution))
        Parameters.new(
          width: width,
          height: height,
          cfg: resolved.call(:cfg),
          steps: resolved.call(:steps),
          sampler_name: resolved.call(:sampler),
          scheduler_name: resolved.call(:scheduler),
          shift: resolved.call(:shift),
        )
      end

      def self.validate_form_selection(run, values, knob)
        return unless knob.kind == :select

        value = values[knob.key].presence || knob.default
        return if knob.options.map(&:to_s).include?(value.to_s)

        run.errors.add(knob.key, 'is not a valid choice')
      end
      private_class_method :validate_form_selection

      # Expansion is opt-in per run: a configured expander class turns on
      # the expanding stage (blank idea + expand-on bounces at submit —
      # base_prompt's presence validation).
      def expand?
        expander_class.present?
      end

      # The prompt the graph samples: the expansion's output when the run
      # carried an expander (a failed expansion fails the run before this
      # is ever read), else the idea itself.
      def final_prompt
        expanded_prompt.presence || base_prompt
      end
    end
  end
end
