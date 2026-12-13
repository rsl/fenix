# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The run's facts as plain data — { label:, value: } entries shared
      # by every surface that reads a run: the show page and the lightbox
      # sidebar. Extracted when the lightbox became the second consumer.
      module Facts
        module_function

        def for(run)
          list = base_entries(run)
          if run.status == 'failed'
            list << { label: 'Reason', value: run.status_reason.presence || 'no reason recorded' }
          end
          list
        end

        def base_entries(run)
          identity_entries(run) + sampler_entries(run) + timing_entries(run)
        end

        def identity_entries(run)
          [
            { label: 'Model', value: run.model.tr('_', ' ').capitalize },
            { label: 'Idea', value: run.base_prompt },
            { label: 'Seed', value: run.seed },
            { label: 'Expander', value: run.expander_class ? run.expander_class.tr('_', ' ') : 'none' },
          ]
        end

        def sampler_entries(run)
          params = run.params
          [
            { label: 'Dimensions', value: dimensions(run) },
            { label: 'Steps', value: params.steps },
            { label: 'Sampler', value: params.sampler_name.tr('_', ' ').capitalize },
            { label: 'Scheduler', value: params.scheduler_name.tr('_', ' ').capitalize },
            { label: 'Shift', value: params.shift },
            { label: 'CFG', value: params.cfg },
            { label: 'LoRAs', value: lora_summary(params) },
            { label: 'Trigger phrases', value: params.triggers.presence&.join(' · ') || 'none' },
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
            { label: 'Created', value: eastern(run.created_at) },
            { label: 'Total', value: RunDuration.label(run) },
            { label: 'Expansion', value: RunDuration.expansion_label(run) },
            { label: 'Render', value: RunDuration.render_label(run) },
          ]
        end

        # App times read as the developer's wall clock — Eastern, 12-hour
        # (rsl 2026-12-13) — never the server's UTC.
        def eastern(time)
          time.in_time_zone('Eastern Time (US & Canada)').strftime('%Y-%m-%d %l:%M:%S %p %Z')
        end

        def dimensions(run) = "#{ run.params.width } × #{ run.params.height }"
      end
    end
  end
end
