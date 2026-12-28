# frozen_string_literal: true

module Components
  module Pages
    module Models
      # The model catalog: registered rows, scanned unregistered files, and
      # the register form — three open folds.
      class Index < Base
        # :reek:LongParameterList -- the closed prop contract, keyword per
        # prop (same shape as Kits::Form's).
        def initialize(models:, scanned:, spec:, values:, url:, errors:, scan_url:, scan_spec:)
          super()
          @models = models
          @scanned = scanned
          @spec = spec
          @values = values
          @url = url
          @errors = errors
          @scan_url = scan_url
          @scan_spec = scan_spec
        end

        def view_template
          render Components::Kits::PageShell.new(title: 'Models') do
            render Components::Kits::Fold.new(label: 'Catalog', open: true) { catalog_fold }
            render Components::Kits::Fold.new(label: 'Scanned files', open: true) { scanned_fold }
            render Components::Kits::Fold.new(label: 'Register a model', open: true) { register_fold }
          end
        end

        private

        def catalog_fold
          render Components::Kits::Table.new(
            columns: %w[Model Slug Family File Status],
            rows: catalog_rows,
            empty: 'No models registered yet.',
          )
        end

        def scanned_fold
          render Components::Kits::Form.new(
            spec: @scan_spec,
            url: @scan_url,
            draft: false,
            submit_label: 'Scan',
          )
          render Components::Kits::Table.new(
            columns: %w[Family File],
            rows: scanned_rows,
            empty: 'No unregistered files scanned.',
          )
        end

        def register_fold
          render Components::Kits::Form.new(
            spec: @spec,
            values: @values,
            url: @url,
            errors: @errors,
            draft: false,
            submit_label: 'Register',
          )
        end

        def catalog_rows
          @models.map do |row|
            {
              cells: [row[:name], row[:slug], row[:family], row[:loader_file], row[:status]],
              href: row[:href],
            }
          end
        end

        def scanned_rows
          @scanned.map do |row|
            {
              cells: [row[:family], row[:file]],
              href: row[:href],
            }
          end
        end
      end
    end
  end
end
