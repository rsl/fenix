# frozen_string_literal: true

module Components
  module Kits
    # A quiet text link: the kit's navigation voice.
    class Link < Base
      def initialize(label:, href:)
        super()
        @label = label
        @href = href
      end

      def view_template
        a(class: 'kit-link', href: @href) { @label }
      end
    end
  end
end
