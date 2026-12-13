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
          [
            { label: 'Idea', value: @run.base_prompt },
            { label: 'Seed', value: @run.seed },
            { label: 'Dimensions', value: dimensions },
            { label: 'CFG', value: @run.params.cfg },
            { label: 'Expander', value: @run.expander_class ? @run.expander_class.tr('_', ' ') : 'none' },
            { label: 'Created', value: @run.created_at.strftime('%Y-%m-%d %H:%M:%S') },
          ]
        end

        def dimensions = "#{ @run.params.width } × #{ @run.params.height }"
      end
    end
  end
end
