# frozen_string_literal: true

module Components
  module Pages
    module Runs
      # The run's delivered image at full size — the viewer pane's truth
      # check; thumbnails belong to the rail. Nil until the box has
      # delivered something: queued and failed runs carry no image.
      module OutputImage
        module_function

        def image_url(run)
          output = run.final_output
          return unless output

          Rails.application.routes.url_helpers.rails_blob_url(output.image, only_path: true)
        end
      end
    end
  end
end
