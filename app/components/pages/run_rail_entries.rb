# frozen_string_literal: true

module Components
  module Pages
    # The run rail's entries, built once for every surface that shows the
    # rail: the record mapped to plain data — status to kit tone, the idea
    # to a short label, the final output to a small variant URL — so the
    # kit renders structure only.
    module RunRailEntries
      THUMB_SIZE = [96, 96].freeze

      module_function

      def for(runs)
        runs.map do |run|
          {
            id: run.id,
            label: run.base_prompt.truncate(48),
            status: run.status,
            tone: RunStatusTone.tone_for(run),
            href: "/t2i/runs/#{ run.id }",
            duration: RunDuration.label(run),
            thumb: thumb_url(run),
            lightbox_url: "/t2i/runs/#{ run.id }.lightbox",
          }
        end
      end

      # The first final output, downsized by Active Storage — nil until
      # the box has delivered something, so queued and failed rows carry
      # no image.
      def thumb_url(run)
        output = run.outputs.order(:id).first
        return unless output&.image&.attached?

        variant = output.image.variant(resize_to_limit: THUMB_SIZE)
        Rails.application.routes.url_helpers.rails_representation_url(variant, only_path: true)
      end
    end
  end
end
