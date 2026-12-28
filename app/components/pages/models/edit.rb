# frozen_string_literal: true

module Components
  module Pages
    module Models
      # The model's edit surface: the PATCH form plus a collapsed Retire
      # fold holding the state row and the retire action.
      class Edit < Base
        # :reek:LongParameterList -- the closed prop contract, keyword per
        # prop (same shape as Kits::Form's).
        def initialize(model:, index_url:, spec:, values:, url:, errors:, retire_url:, retire_spec:)
          super()
          @model = model
          @index_url = index_url
          @spec = spec
          @values = values
          @url = url
          @errors = errors
          @retire_url = retire_url
          @retire_spec = retire_spec
        end

        def view_template
          render Components::Kits::PageShell.new(title: "Edit #{ @model.name }") do
            render Components::Kits::Link.new(label: 'Back to models', href: @index_url)
            render Components::Kits::Form.new(
              spec: @spec,
              values: @values,
              url: @url,
              errors: @errors,
              draft: false,
              method: 'patch',
              submit_label: 'Save',
            )
            render Components::Kits::Fold.new(label: 'Retire', open: false) { retire_fold }
          end
        end

        private

        def retire_fold
          render Components::Kits::Details.new(entries: retire_state)
          return if @model.discarded?

          render Components::Kits::Form.new(
            spec: @retire_spec,
            url: @retire_url,
            draft: false,
            submit_label: 'Retire',
          )
        end

        def retire_state
          [
            name: 'State',
            entries: [label: 'State', value: @model.discarded? ? 'retired' : 'active'],
          ]
        end
      end
    end
  end
end
