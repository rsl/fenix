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
              p(class: 'kit-lightbox-empty') { 'No output yet' }
            end
          end
          comment { 'sidebar' }
          header_row
          render Components::Kit::Details.new(entries: Facts.for(@run))
        end

        private

        # The sidebar's header row: the bold run id, the status badge, the
        # created stamp right-aligned (chimera's header anatomy).
        def header_row
          header(class: 'kit-lightbox-header') do
            span(class: 'kit-lightbox-run-id') { "##{ @run.id }" }
            render Components::Kit::Badge.new(label: @run.status, tone: RunStatusTone.tone_for(@run))
            span(class: 'kit-lightbox-created') { Facts.created_label(@run) }
          end
        end

        # The first final output at full size — the viewer pane is the
        # truth check; thumbnails belong to the rail.
        def image_url
          output = @run.outputs.order(:id).first
          return unless output&.image&.attached?

          Rails.application.routes.url_helpers.rails_blob_url(output.image, only_path: true)
        end
      end
    end
  end
end
