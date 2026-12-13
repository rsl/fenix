# frozen_string_literal: true

module Components
  module Pages
    # Pages compose kit components into full documents; controllers render
    # them directly. The home page: the shell, the t2i form, the visitor's
    # fold state and the last-seed affordance.
    class Home < Base
      def initialize(last_seed:, fold_states:)
        super()
        @last_seed = last_seed
        @fold_states = fold_states
      end

      def view_template
        render Components::Kit::PageShell.new(title: 'Fenix') do
          render Components::Kit::Form.new(
            spec: Comfy::FormSpec::T2I,
            values: {},
            last_seed: @last_seed,
            fold_states: @fold_states,
          )
        end
      end
    end
  end
end
