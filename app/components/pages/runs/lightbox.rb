# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The lightbox surface: the run's final output in a viewer pane, the
      # run's facts beside it — the fragment the workspace's lightbox
      # dialog fetches on open (the .lightbox format of the run view's
      # address). Read straight off the record; a run without output yet
      # shows a plain placeholder pane. The sidebar carries a header row —
      # run id, status, created stamp — then the grouped facts.
      class Lightbox < Base
        # The history walk's two queries: the nearest newer (previous) and
        # nearest older (next) run by id.
        NEIGHBOR_QUERIES = {
          newer: ->(runs, id) { runs.where(id: (id + 1)..).minimum(:id) },
          older: ->(runs, id) { runs.where(id: ...id).maximum(:id) },
        }.freeze

        def initialize(run:)
          super()
          @run = run
        end

        def view_template
          output_pane
          comment { 'sidebar' }
          header_row
          render Components::Kits::Details.new(entries: Facts.for(@run))
        end

        private

        def output_pane
          url = OutputImage.image_url(@run)
          figure(class: 'kit-lightbox-figure') do
            if url
              img(class: 'kit-lightbox-image', src: url, alt: @run.base_prompt)
            else
              p(class: 'kit-lightbox-empty') { empty_label }
            end
          end
        end

        # The sidebar's header row: the bold run id, the status badge, the
        # created stamp right-aligned (chimera's header anatomy). The walk
        # stamps ride here — the lightbox controller reads its literal
        # history neighbors (discarded tombstones skipped) off the sidebar
        # root, so stepping spans every run, not the page's rail window.
        def header_row
          header(
            class: 'kit-lightbox-header',
            data: {
              lightbox_prev_id: neighbor(:newer),
              lightbox_next_id: neighbor(:older),
            },
          ) do
            span(class: 'kit-lightbox-run-id') { "##{ @run.id }" }
            render RunStatusTone.badge_for(@run)
            span(class: 'kit-lightbox-created') { Facts.created_label(@run) }
          end
        end

        # The literal history walk: the nearest newer (previous) or older
        # (next) run by id — the record is the truth, the page's rail
        # window is not the boundary. Failed runs stay out of the walk
        # (they carry no image to browse) and so do discarded tombstones.
        # nil is an end; the controller clamps.
        def neighbor(direction)
          runs = Comfy::Run.where(discarded_at: nil).where.not(status: 'failed')
          NEIGHBOR_QUERIES.fetch(direction).call(runs, @run.id)&.to_s
        end

        # A failed run's stage says so — the sidebar's Reason row carries
        # the why; the placeholder names the state, not a wait.
        def empty_label
          @run.failed? ? 'The run failed — no output' : 'No output yet'
        end
      end
    end
  end
end
