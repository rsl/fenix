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
        def initialize(run:)
          super()
          @run = run
        end

        def view_template
          figure(class: 'kit-lightbox-figure') do
            if image_url
              img(class: 'kit-lightbox-image', src: image_url, alt: @run.base_prompt)
            else
              p(class: 'kit-lightbox-empty') { empty_label }
            end
          end
          comment { 'sidebar' }
          header_row
          render Components::Kit::Details.new(entries: Facts.for(@run))
        end

        private

        # The sidebar's header row: the bold run id, the status badge, the
        # created stamp right-aligned (chimera's header anatomy). The walk
        # stamps ride here — the lightbox controller reads its literal
        # history neighbors (discarded tombstones skipped) off the sidebar
        # root, so stepping spans every run, not the page's rail window.
        def header_row
          header(
            class: 'kit-lightbox-header',
            data: {
              lightbox_prev_id: newer_neighbor,
              lightbox_next_id: older_neighbor,
            },
          ) do
            span(class: 'kit-lightbox-run-id') { "##{ @run.id }" }
            render Components::Kit::Badge.new(label: @run.status, tone: RunStatusTone.tone_for(@run))
            span(class: 'kit-lightbox-created') { Facts.created_label(@run) }
          end
        end

        # The literal history walk: the nearest newer (previous) or older
        # (next) run by id — the record is the truth, the page's rail
        # window is not the boundary. Failed runs stay out of the walk
        # (they carry no image to browse) and so do discarded tombstones.
        # nil is an end; the controller clamps.
        def newer_neighbor
          Comfy::Run.where(discarded_at: nil).where.not(status: 'failed')
            .where(id: (@run.id + 1)..).minimum(:id)&.to_s
        end

        def older_neighbor
          Comfy::Run.where(discarded_at: nil).where.not(status: 'failed')
            .where(id: ...@run.id).maximum(:id)&.to_s
        end

        # A failed run's stage says so — the sidebar's Reason row carries
        # the why; the placeholder names the state, not a wait.
        def empty_label
          @run.failed? ? 'The run failed — no output' : 'No output yet'
        end

        # The first final output that actually carries its image at full
        # size — the viewer pane is the truth check; thumbnails belong to
        # the rail. Empty rows (a listener killed between create and
        # attach) are walked past, not shown as missing.
        def image_url
          output = @run.outputs.order(:id).detect { |candidate| candidate.image.attached? }
          return unless output

          Rails.application.routes.url_helpers.rails_blob_url(output.image, only_path: true)
        end
      end
    end
  end
end
