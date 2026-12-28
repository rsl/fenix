# frozen_string_literal: true

module Components
  module Pages
    module Families
      # The families catalog: one table of every family row.
      class Index < Base
        def initialize(rows:)
          super()
          @rows = rows
        end

        def view_template
          render Components::Kits::PageShell.new(title: 'Families') do
            render Components::Kits::Table.new(
              columns: %w[Family Models Status],
              rows: table_rows,
              empty: 'No families yet.',
            )
          end
        end

        private

        def table_rows
          @rows.map do |row|
            {
              cells: [row[:name], row[:models_count].to_s, row[:status]],
              href: row[:href],
            }
          end
        end
      end
    end
  end
end
