# frozen_string_literal: true

module Components
  module Kits
    # The breaker pause banner: one quiet row naming the tripped endpoint's
    # reason with a manual Resume control beside it. The kit renders
    # structure only — the page computes whether dispatch is paused and the
    # reason to show. The resume form rides Kits::PostForm, escaping its
    # enclosing turbo-frame so the redirect renders the full page instead
    # of a frame fragment.
    class PausedNotice < Base
      def initialize(reason:, resume_url:)
        super()
        @reason = reason
        @resume_url = resume_url
      end

      def view_template
        div(class: 'kit-paused-notice') do
          span(class: 'kit-paused-notice-reason') { "Queue paused — #{ @reason }" }
          render PostForm.new(
            url: @resume_url,
            form_class: 'kit-paused-notice-form',
            button_class: 'kit-paused-notice-resume',
            label: 'Resume',
          )
        end
      end
    end
  end
end
