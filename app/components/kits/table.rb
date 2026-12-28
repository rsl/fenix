# frozen_string_literal: true

module Components
  module Kits
    # A hairline table for catalog rows. Rows are plain data — { cells:,
    # href: } — mapped by the page; a non-nil href links the first cell.
    class Table < Base
      def initialize(columns:, rows:, empty: 'Nothing here yet.')
        super()
        @columns = columns
        @rows = rows
        @empty = empty
      end

      def view_template
        if @rows.empty?
          p(class: 'kit-table-empty') { @empty }
        else
          table(class: 'kit-table') do
            render_head
            render_body
          end
        end
      end

      private

      def render_head
        thead do
          tr do
            @columns.each { |column| th(class: 'kit-table-head') { column } }
          end
        end
      end

      def render_body
        tbody do
          @rows.each { |row| render_row(row) }
        end
      end

      def render_row(row)
        tr(class: 'kit-table-row') do
          row[:cells].each_with_index { |cell, index| render_cell(cell, index, row[:href]) }
        end
      end

      def render_cell(cell, index, href)
        td(class: 'kit-table-cell') do
          if index.zero? && href
            a(class: 'kit-table-link', href: href) { cell }
          else
            plain(cell)
          end
        end
      end
    end
  end
end
