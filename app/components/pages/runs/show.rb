# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The run surface: state read straight off the record — status as a
      # badge, the run's facts as a details list, the failure reason when
      # one is noted. Live from record state; no client truth. The fact
      # mapping itself lives on Facts, shared with the lightbox sidebar.
      class Show < Base
        def initialize(run:)
          super()
          @run = run
        end

        def badge
          Components::Kit::Badge.new(label: @run.status, tone: RunStatusTone.tone_for(@run))
        end

        def view_template
          render Components::Kit::PageShell.new(title: "Run #{ @run.id }") do
            render badge
            render Components::Kit::Details.new(entries: Facts.for(@run))
          end
        end
      end
    end
  end
end
