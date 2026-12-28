# frozen_string_literal: true

module Components
  module Kits
    # A status chip. The tone is kit vocabulary (neutral/active/done/failed);
    # mapping a domain state onto a tone is the page's job.
    class Badge < Base
      TONES = %i[neutral active done failed].freeze

      def initialize(label:, tone: :neutral)
        super()
        @label = label
        @tone = tone
        raise ArgumentError, "unknown badge tone: #{ tone.inspect }" if TONES.exclude?(tone)
      end

      def view_template
        span(class: "kit-badge kit-badge-#{ @tone }") { @label }
      end
    end
  end
end
