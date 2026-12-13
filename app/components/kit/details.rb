# frozen_string_literal: true

module Components
  module Kit
    # A label/value list for a record's facts — the read-side companion to
    # the form. Entries are plain data: { label:, value: } hashes.
    class Details < Base
      def initialize(entries:)
        super()
        @entries = entries
      end

      def view_template
        dl(class: 'kit-details') do
          @entries.each do |entry|
            div(class: 'kit-details-row') do
              dt(class: 'kit-details-label') { entry[:label] }
              dd(class: 'kit-details-value') { entry[:value] }
            end
          end
        end
      end
    end
  end
end
