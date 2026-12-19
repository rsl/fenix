# frozen_string_literal: true

module Components
  module Kit
    # The breaker pause banner: one quiet row naming the tripped endpoint's
    # reason with a manual Resume control beside it. The kit renders
    # structure only — the page computes whether dispatch is paused and the
    # reason to show. The form escapes its enclosing turbo-frame so the
    # resume redirect renders the full page instead of a frame fragment.
    class PausedNotice < Base
      include Phlex::Rails::Helpers::FormAuthenticityToken

      def initialize(reason:, resume_url:)
        super()
        @reason = reason
        @resume_url = resume_url
      end

      def view_template
        div(class: 'kit-paused-notice') do
          span(class: 'kit-paused-notice-reason') { "Queue paused — #{ @reason }" }
          form(
            method: 'post',
            action: @resume_url,
            class: 'kit-paused-notice-form',
            data: { turbo_frame: '_top' },
          ) do
            render_csrf_token
            button(class: 'kit-paused-notice-resume', type: 'submit') { 'Resume' }
          end
        end
      end

      private

      # A live form carries its CSRF token — the raw form tag gets no token
      # for free, unlike form_with. Standalone renders (the specs) have no
      # view context and no session, so the guard reads as no token there;
      # every real render has both.
      # :reek:NilCheck
      def render_csrf_token
        return if view_context.nil?

        input(type: 'hidden', name: 'authenticity_token', value: form_authenticity_token, autocomplete: 'off')
      end
    end
  end
end
