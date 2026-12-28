# frozen_string_literal: true

module Components
  module Pages
    module Families
      # The family's edit surface: the name form, PATCHed to the family.
      class Edit < Base
        def initialize(family:, show_url:, spec:, values:, url:, errors:)
          super()
          @family = family
          @show_url = show_url
          @spec = spec
          @values = values
          @url = url
          @errors = errors
        end

        def view_template
          render Components::Kits::PageShell.new(title: "Edit #{ @family.name }") do
            render Components::Kits::Link.new(label: 'Back to family', href: @show_url)
            render Components::Kits::Form.new(
              spec: @spec,
              values: @values,
              url: @url,
              errors: @errors,
              draft: false,
              method: 'patch',
              submit_label: 'Save',
            )
          end
        end
      end
    end
  end
end
