# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The run surface: state read straight off the record — status as a
      # badge, the run's facts as a details list, the failure reason when
      # one is noted. Live from record state; no client truth.
      class Show < Base
        # Kit tones for lifecycle states — the page maps, the kit colors.
        TONE_FOR_STATUS = {
          queued: :neutral,
          pending: :neutral,
          expanding: :active,
          rendering: :active,
          done: :done,
          failed: :failed,
        }.freeze

        def initialize(run:)
          super()
          @run = run
        end

        def badge
          Components::Kit::Badge.new(label: @run.status, tone: TONE_FOR_STATUS.fetch(@run.status.to_sym, :neutral))
        end

        def view_template
          render Components::Kit::PageShell.new(title: "Run #{ @run.id }") do
            render badge
            render Components::Kit::Details.new(entries: entries)
          end
        end

        private

        def entries
          list = base_entries
          if @run.status == 'failed'
            list << { label: 'Reason', value: @run.status_reason.presence || 'no reason recorded' }
          end
          list
        end

        def base_entries
          identity_entries + sampler_entries + timing_entries
        end

        def identity_entries
          [
            { label: 'Model', value: @run.model.tr('_', ' ').capitalize },
            { label: 'Idea', value: @run.base_prompt },
            { label: 'Seed', value: @run.seed },
            { label: 'Expander', value: @run.expander_class ? @run.expander_class.tr('_', ' ') : 'none' },
          ]
        end

        def sampler_entries
          params = @run.params
          [
            { label: 'Dimensions', value: dimensions },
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

        def timing_entries
          [label: 'Created', value: @run.created_at.strftime('%Y-%m-%d %H:%M:%S')]
        end

        def dimensions = "#{ @run.params.width } × #{ @run.params.height }"
      end
    end
  end
end
