# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The run's facts as plain data — grouped { name:, entries: } groups
      # of { label:, value: } rows, shared by every surface that reads a
      # run: today that's the lightbox sidebar. Group names are fenix's
      # own (Identity / Sampler / Mix / Timing); the sidebar's group tier
      # renders them as faint caps labels with dividers between groups
      # only.
      module Facts
        TIME_ZONE = 'Eastern Time (US & Canada)'

        module_function

        def for(run)
          groups = base_groups(run)
          if run.status == 'failed'
            reason = { label: 'Reason', value: run.status_reason.presence || 'no reason recorded' }
            groups << { name: nil, entries: [reason] }
          end
          groups
        end

        # A select knob's display label — the model spec's own lookup, so
        # the read side renders exactly what the form renders.
        def option_label(spec, key, value)
          spec.find(key).label_for(value)
        end

        # The spec the run's model renders — its family's voice knobs
        # carry the option labels the facts show.
        def model_spec(run)
          Comfy::FormSpecs::T2I.build(Comfy::Model.resolve_or_default(run.model))
        end

        def base_groups(run)
          [
            { name: 'Identity', entries: identity_entries(run) },
            { name: 'Sampler', entries: sampler_entries(run) },
            { name: 'Mix', entries: mix_entries(run) },
            { name: 'Timing', entries: timing_entries(run) },
          ]
        end

        def identity_entries(run)
          [
            { label: 'Model', value: Comfy::Model.resolve_or_default(run.model).name },
            { label: 'Idea', value: run.base_prompt },
            { label: 'Expanded', value: run.expanded_prompt.presence || 'none' },
            { label: 'Seed', value: run.seed },
            { label: 'Expander', value: run.expander_class ? run.expander_class.tr('_', ' ') : 'none' },
          ]
        end

        def sampler_entries(run)
          params = run.params
          spec = model_spec(run)
          [
            { label: 'Dimensions', value: dimensions(run) },
            { label: 'Steps', value: params.steps },
            { label: 'Sampler', value: option_label(spec, :sampler, params.sampler_name) },
            { label: 'Scheduler', value: option_label(spec, :scheduler, params.scheduler_name) },
            { label: 'Shift', value: params.shift },
            { label: 'CFG', value: params.cfg },
          ]
        end

        # The applied mix: the LoRA chain in run order with its shared
        # model/clip strength, and the trigger phrases.
        def mix_entries(run)
          params = run.params
          [
            { label: 'LoRAs', value: lora_summary(params) },
            { label: 'Triggers', value: params.triggers.presence&.join(' · ') || 'none' },
          ]
        end

        # The dispatched chain in run order — name with its shared
        # model/clip strength; the empty chain reads as none.
        def lora_summary(params)
          return 'none' if params.loras.empty?

          params.loras.map { |lora| "#{ lora[:name] } (#{ lora[:strength] })" }.join(' · ')
        end

        def timing_entries(run)
          [
            { label: 'Total', value: RunDuration.label(run) },
            { label: 'Expansion', value: RunDuration.expansion_label(run) },
            { label: 'Render', value: RunDuration.render_label(run) },
          ]
        end

        # The sidebar header's created stamp — Eastern, the developer's
        # wall clock (rsl 2026-12-13), compact: the Timing group carries
        # the durations, not a second full timestamp.
        def created_label(run)
          run.created_at.in_time_zone(TIME_ZONE).strftime('%b %-e %l:%M %p')
        end

        def dimensions(run) = "#{ run.params.width } × #{ run.params.height }"
      end
    end
  end
end
