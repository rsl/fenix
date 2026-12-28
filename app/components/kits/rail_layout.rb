# frozen_string_literal: true

module Components
  module Kits
    # The workspace's two regions: a rail column beside the main region.
    # Layout structure only — the contents are whatever the page renders
    # into each region.
    class RailLayout < Base
      def initialize(rail:, main:)
        super()
        @rail = rail
        @main = main
      end

      def view_template
        div(class: 'kit-rail-layout') do
          div(class: 'kit-rail-layout-main') { render @main }
          aside(class: 'kit-rail-layout-aside') { render @rail }
        end
      end
    end
  end
end
