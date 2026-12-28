# frozen_string_literal: true

module Components
  module Pages
    module Families
      # One family's read surface: identity facts, recipe, voice knobs, and
      # the models it owns.
      class Show < Base
        def initialize(family:, edit_url:, models:)
          super()
          @family = family
          @edit_url = edit_url
          @models = models
        end

        def view_template
          render Components::Kits::PageShell.new(title: @family.name) do
            render Components::Kits::Link.new(label: 'Edit family', href: @edit_url)
            render Components::Kits::Details.new(entries: family_details)
            render Components::Kits::Table.new(
              columns: %w[Role As Piece Values],
              rows: recipe_rows,
            )
            render Components::Kits::Table.new(
              columns: %w[Key Kind Default Options],
              rows: voice_knob_rows,
            )
            render Components::Kits::Table.new(
              columns: %w[Model Slug File Status],
              rows: model_rows,
              empty: 'No models in this family.',
            )
          end
        end

        private

        def family_details
          [
            name: 'Family',
            entries: [
              { label: 'Name', value: @family.name },
              { label: 'Status', value: @family.discarded? ? 'retired' : 'active' },
              { label: 'Models', value: @models.size.to_s },
            ],
          ]
        end

        def recipe_rows
          recipe_entries('load', @family.load_entries) + recipe_entries('sample', @family.sample_entries)
        end

        def recipe_entries(role, entries)
          entries.map do |entry|
            {
              cells: [role, entry[:as].to_s, entry[:piece].to_s, values_label(entry[:values])],
              href: nil,
            }
          end
        end

        def values_label(values)
          return '—' if values.blank?

          values.map { |key, value| "#{ key }=#{ value }" }.join(', ')
        end

        def voice_knob_rows
          Array(@family.voice_knobs).map do |declaration|
            {
              cells: [
                declaration['key'],
                declaration['kind'],
                default_label(declaration),
                options_label(declaration),
              ],
              href: nil,
            }
          end
        end

        # :reek:NilCheck -- an absent default is a real state: the knob
        # declares none.
        def default_label(declaration)
          value = declaration['default']
          value.nil? ? '—' : value.to_s
        end

        def options_label(declaration)
          options = Array(declaration['options'])
          options.empty? ? '—' : options.join(', ')
        end

        def model_rows
          @models.map do |row|
            {
              cells: [row[:name], row[:slug], row[:loader_file], row[:status]],
              href: row[:href],
            }
          end
        end
      end
    end
  end
end
