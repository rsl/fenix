# frozen_string_literal: true

module Components
  module Pages
    # The kit tone for a run lifecycle state — the page maps, the kit
    # colors. Shared by every surface that shows a run's status.
    module RunStatusTone
      TONE_FOR_STATUS = {
        queued: :neutral,
        pending: :neutral,
        expanding: :active,
        rendering: :active,
        done: :done,
        failed: :failed,
      }.freeze

      def self.tone_for(run)
        TONE_FOR_STATUS.fetch(run.status.to_sym, :neutral)
      end

      # The status badge every surface renders for a run — the lifecycle
      # state verbatim over the mapped kit tone.
      def self.badge_for(run)
        Components::Kits::Badge.new(label: run.status, tone: tone_for(run))
      end
    end
  end
end
