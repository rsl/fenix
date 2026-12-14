# A t2i run: owns the idea (base prompt), expansion toggles, and its
# params shape. Lifecycle and shared columns live on Comfy::Run.
module Comfy
  class Run
    class T2I < ::Comfy::Run
      # The form vocabulary — the keys the t2i form posts, in spec order.
      # loras and triggers are structured (loras[NAME][active/strength],
      # triggers[]), not scalars.
      # The form contract's keys, verbatim — anything else posted is a
      # programming error and raises in form_values.
      FORM_KEYS = %i[
        model
        idea
        expander
        depth
        aspect
        resolution
        seed
        steps
        sampler
        scheduler
        shift
        cfg
        loras
        triggers
        sharpen_on
        sharpen_amount
        halation_on
        halation_preset
        halation_strength
        grain_on
        grain_weight
        dither_on
        dither_strength
        batch
      ].freeze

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
      # both submit seams, and the rail learns the run exists. The jobs
      # process owns everything after this.
      after_create_commit do
        Comfy::RunJob.perform_later(self)
        Fenix::Signals.broadcast_rail(self)
      end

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
        submit_batch!(values).first
      end

      # The batch queue (chimera's carried over): the form's batch knob
      # queues N copies of the submitted state. Every record is built
      # from the same values, but each rolls its own seed — a blank seed
      # is the norm, a pinned seed walks +1 per copy so a batch still
      # samples N distinct results. Each create enqueues its own job; the
      # gate serializes the batch FIFO on the box.
      # :reek:TooManyStatements — one coherent walk — splitting it would scatter the invariant
      def self.submit_batch!(values)
        first = build_submitted_run(values, submitted_seed(values, 0))
        validate_form_selections!(first, values)
        first.save!(context: :submit)
        [first] + (1...batch_count(values)).map do |index|
          build_submitted_run(values, submitted_seed(values, index)).tap do |run|
            run.save!(context: :submit)
          end
        end
      end

      # Called only after validate_form_selections! has checked the batch
      # knob against its options — a tampered count never reaches here.
      def self.batch_count(values)
        values.fetch(:batch, '1').to_i
      end

      # Blank seed: each copy rolls its own (chimera's rule). A pinned
      # seed walks +1 per copy so a batch still samples N distinct results
      # — the first copy stores the pinned value verbatim, so the format
      # validation still bounces a non-numeric pin.
      # :reek:NilCheck -- blank vs pinned is the real branch: blank rolls,
      # pinned walks.
      def self.submitted_seed(values, index)
        pinned = values[:seed].presence
        return generate_seed if pinned.nil?
        return pinned if index.zero?

        (pinned.to_i + index).to_s
      end

      def self.build_submitted_run(values, seed)
        new(
          model: values[:model],
          base_prompt: values[:idea],
          seed: seed,
          params: form_parameters(values),
          expander_class: values[:expander] == 'none' ? nil : values[:expander],
          expander_depth: values[:depth],
        )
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
        validate_form_loras!(run, values)
        raise ActiveRecord::RecordInvalid, run if run.errors.any?
      end

      # Dimensions derive from the aspect and resolution knobs — the same
      # computation the record stores — and the sampler tail resolves blank
      # values to the spec defaults, which derive from the Krea2 preset.
      # The LoRA chain and trigger phrases map onto their params members:
      # only ACTIVE loras ride (the draft keeps inactive ones for the
      # visitor), in posted order — the run order.
      def self.form_parameters(values)
        resolved = ->(key) { values[key].presence || FormSpec::T2I.find(key).default }
        width, height = Dimensions.call(resolved.call(:aspect), resolved.call(:resolution))
        Parameters.new(
          **form_scalar_parameters(resolved),
          width: width,
          height: height,
          loras: form_loras(values[:loras]),
          triggers: form_triggers(values[:triggers]),
        )
      end

      # The spec-order scalar knobs, resolved to their defaults — geometry
      # stays in form_parameters (it needs the Dimensions call), the loras/
      # triggers structured members map separately.
      def self.form_scalar_parameters(resolved)
        {
          cfg: resolved.call(:cfg),
          steps: resolved.call(:steps),
          sampler_name: resolved.call(:sampler),
          scheduler_name: resolved.call(:scheduler),
          shift: resolved.call(:shift),
          **form_post_parameters(resolved),
        }
      end

      # The print-finishing knobs. The presence-resolved callable is safe
      # for toggles after all: an unchecked box posts 'false', whose
      # .presence is the truthy string 'false' — it reaches the coercion
      # and maps to false; a true absence falls to the spec default.
      # :reek:DuplicateMethodCall and Metrics/AbcSize -- one mapping line
      # per knob; the knob list is the contract's size.
      # rubocop:disable-next Metrics/AbcSize -- the knob list is the
      # contract's size; a hash loop would hide the members.
      def self.form_post_parameters(resolved)
        {
          sharpen_on: Parameters.coerce_flag(resolved.call(:sharpen_on)),
          sharpen_amount: Float(resolved.call(:sharpen_amount)),
          halation_on: Parameters.coerce_flag(resolved.call(:halation_on)),
          halation_preset: String(resolved.call(:halation_preset)),
          halation_strength: Float(resolved.call(:halation_strength)),
          grain_on: Parameters.coerce_flag(resolved.call(:grain_on)),
          grain_weight: Float(resolved.call(:grain_weight)),
          dither_on: Parameters.coerce_flag(resolved.call(:dither_on)),
          dither_strength: Float(resolved.call(:dither_strength)),
        }
      end

      # The posted chip state: loras[NAME][active] + [strength]. Inactive
      # or blank-named entries drop out; an unparseable strength raises —
      # the caller validates before construction (validate_form_loras!).
      def self.form_loras(raw)
        raw.to_h.filter_map do |name, state|
          state = state.to_h.symbolize_keys
          next unless state[:active].to_s == 'true'
          next if name.strip.empty?

          { name: name.strip, strength: Float(state[:strength].presence || 1.0) }
        end
      end

      # The on trigger phrases, trimmed, in posted order.
      def self.form_triggers(raw)
        Array(raw).map(&:to_s).map(&:strip).reject(&:empty?)
      end

      # A garbage strength is a form error, not a crash: each active
      # entry's strength must parse before form_parameters ever runs.
      def self.validate_form_loras!(run, values)
        values[:loras].to_h.each do |name, state|
          state = state.to_h.symbolize_keys
          next unless state[:active].to_s == 'true'

          begin
            Float(state[:strength].presence || 1.0)
          rescue ArgumentError, TypeError
            run.errors.add(:loras, "strength for #{ name } must be a number")
          end
        end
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
