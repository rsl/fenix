# frozen_string_literal: true

module Components
  module Pages
    # Pages compose kit components into full documents; controllers render
    # them directly. The home page: the shell, the t2i form, the visitor's
    # fold state and the last-seed affordance. On a bounced submit the
    # controller re-renders it with the visitor's values, the errors under
    # their knobs, and the submit wired.
    class Home < Base
      def initialize(last_seed:, fold_states:, url: nil, values: {}, errors: {}, lora_options: [], lora_words: {})
        super()
        @last_seed = last_seed
        @fold_states = fold_states
        @url = url
        @values = values
        @errors = errors
        @lora_options = lora_options
        @lora_words = lora_words
      end

      def view_template
        render Components::Kit::PageShell.new(title: 'Fenix') do
          render Components::Kit::Form.new(
            spec: Comfy::FormSpec::T2I,
            values: @values,
            url: @url,
            last_seed: @last_seed,
            fold_states: @fold_states,
            errors: @errors,
            scope: 't2i',
            reset_url: '/runs/t2i/reset',
            lora_options: @lora_options,
            lora_words: @lora_words,
          )
        end
      end
    end
  end
end
