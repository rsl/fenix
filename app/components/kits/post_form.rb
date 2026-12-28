# frozen_string_literal: true

module Components
  module Kits
    # The escaping POST form: a raw form tag carrying its own CSRF token
    # and one submit button. The form escapes its enclosing turbo-frame so
    # a redirect renders the full page instead of a frame fragment — the
    # paused notice's resume and the clear control are its two consumers.
    class PostForm < Base
      def initialize(url:, form_class:, button_class:, label:)
        super()
        @url = url
        @form_class = form_class
        @button_class = button_class
        @label = label
      end

      def view_template
        form(
          method: 'post',
          action: @url,
          class: @form_class,
          data: { turbo_frame: '_top' },
        ) do
          render_csrf_token
          button(class: @button_class, type: 'submit') { @label }
        end
      end
    end
  end
end
