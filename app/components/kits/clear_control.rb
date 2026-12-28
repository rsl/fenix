# frozen_string_literal: true

module Components
  module Kits
    # The quiet clear control: one POST form with a single button. The
    # page decides when clearing applies and hands the url; absent url,
    # nothing renders — the kit carries no domain vocabulary. The form
    # rides Kits::PostForm, escaping its enclosing turbo-frame so the
    # redirect renders the full page, matching the paused notice's resume.
    class ClearControl < Base
      def initialize(url:)
        super()
        @url = url
      end

      def view_template
        div(class: 'kit-clear-control') do
          render PostForm.new(
            url: @url,
            form_class: 'kit-clear-control-form',
            button_class: 'kit-clear-control-button',
            label: 'Clear',
          )
        end
      end
    end
  end
end
