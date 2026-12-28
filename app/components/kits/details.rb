# frozen_string_literal: true

module Components
  module Kits
    # A grouped label/value list for a record's facts — the read-side
    # companion to the form. Entries are groups: { name:, entries: } with
    # { label:, value: } rows. Each group wears a faint caps tier; the
    # divider falls between groups only, never between rows. A nil group
    # name renders its rows bare under the divider — a floating row, like
    # a failure reason.
    class Details < Base
      def initialize(entries:)
        super()
        @entries = entries
      end

      def view_template
        dl(class: 'kit-details') do
          @entries.each do |group|
            div(class: 'kit-details-group') do
              span(class: 'kit-details-group-name') { group[:name] } if group[:name]
              group[:entries].each { |entry| row(entry) }
            end
          end
        end
      end

      private

      def row(entry)
        div(class: 'kit-details-row') do
          dt(class: 'kit-details-label') { entry[:label] }
          dd(class: 'kit-details-value') { entry[:value] }
        end
      end
    end
  end
end
