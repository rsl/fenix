# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The active slot: the pinned in-flight run above the rail — its
      # latest output at size, the status badge beside it. Renders
      # straight off the record; the rail assembly renders it only when
      # a live run exists (chimera's rule: no run, no slot).
      class ActiveSlot < Base
        def initialize(run:)
          super()
          @run = run
        end

        def view_template
          div(
            class: 'kit-active-slot',
            data: {
              controller: 'pages--active-slot',
              pages__active_slot_run_id_value: @run.id,
            },
          ) do
            media
            caption
          end
        end

        private

        # The media box: the run's latest output when the box has
        # delivered one, otherwise the hold box waiting for the relay's
        # preview frames. The wrapper claims the box shape — the run's
        # OWN aspect (the record's stored dimensions), not a square —
        # permanently, empty or painted, so a frame swap never changes
        # the layout; the preview letterboxes inside it.
        def media
          div(
            class: 'kit-active-slot-media',
            style: "aspect-ratio: #{ aspect_ratio };",
            data: { active_slot_media: true },
          ) do
            if image_url
              img(class: 'kit-active-slot-image', src: image_url, alt: @run.base_prompt)
            else
              div(class: 'kit-active-slot-empty')
            end
          end
        end

        # The stored render dimensions — width over height as a CSS
        # ratio; a non-t2i run falls back to the square.
        def aspect_ratio
          return '1 / 1' unless @run.is_a?(Comfy::Run::T2I)
          return '1 / 1' if @run.params.height.zero?

          Rational(@run.params.width, @run.params.height).to_s
        end

        # The badge, the run's idea, and the elapsed time — the slot's
        # identity line.
        def caption
          div(class: 'kit-active-slot-caption') do
            render Components::Kit::Badge.new(label: @run.status, tone: RunStatusTone.tone_for(@run))
            span(class: 'kit-active-slot-label') { @run.base_prompt.truncate(48) }
            span(class: 'kit-active-slot-duration') { RunDuration.label(@run) }
          end
        end

        # The first output carrying its image at full size — the slot is
        # the close look; thumbnails belong to the rail below.
        def image_url
          output = @run.outputs.order(:id).detect { |candidate| candidate.image.attached? }
          return unless output

          Rails.application.routes.url_helpers.rails_blob_url(output.image, only_path: true)
        end
      end
    end
  end
end
