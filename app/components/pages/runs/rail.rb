# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The rail region's assembly: the active slot above the run rail —
      # one turbo-frame, one reload, both painted from the records. The
      # slot renders only while a run is in flight (pending through
      # rendering); finished queues show the rail alone.
      class Rail < Base
        def initialize(runs:, url: nil)
          super()
          @runs = runs
          @url = url
        end

        def view_template
          render Components::Kits::RunRail.new(
            entries: RunRailEntries.for(@runs),
            url: @url,
            slot: (ActiveSlot.new(run: active_run) if active_run),
            notice: paused_notice,
            clear_url: clear_url,
          )
        end

        private

        # The rail's clear control renders only while a waiting run exists
        # — queued or breaker-paused, the same live scope the rail reads.
        def clear_url
          '/t2i/runs/clear' if live_scope.exists?(status: Comfy::Runs::Deletion::WAITING_STATUSES)
        end

        # The breaker pause banner rides inside the rail's frame so it
        # appears and clears live with the run signals. Nil while dispatch
        # is open — no notice, no dead control.
        def paused_notice
          pause_reason = Pipelines::Breakers.pause_reason
          return unless pause_reason

          Components::Kits::PausedNotice.new(reason: pause_reason, resume_url: '/t2i/runs/resume')
        end

        # The pinned run, picked from the records — never from the rail's
        # window: a batch queues copies newer than the rendering run, so
        # the window can be all queued while the renderer ages off it
        # (the preview said "queued" bug). The pin preference runs in SQL
        # over every live run, so the slot is accurate whatever the
        # window holds.
        def active_run
          @active_run ||= live_scope.order(Arel.sql(RunRailEntries.pin_order), :id).includes(:outputs).first
        end

        def live_scope
          Comfy::Run.where(discarded_at: nil).where(status: RunRailEntries::LIVE_STATUSES)
        end
      end
    end
  end
end
