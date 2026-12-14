# frozen_string_literal: true

module Components
  module Pages
    module T2I
      # The t2i workspace: the form and the run rail beside it — the run
      # rail live via its signal stream, the form as the submission seam
      # built it. Pages compose kit components and nothing else.
      class Workspace < Base
        include RunStatusTone

        # The closed prop contract: every prop the workspace page needs,
        # keyword per line — an options object would trade named props for
        # a nested hash every call site destructures.
        # :reek:LongParameterList -- the closed prop contract, keyword per
        # prop (same shape as Kit::Form's).
        def initialize(
          last_seed:,
          fold_states:,
          rail_url:,
          url: nil,
          values: {},
          errors: {},
          lora_options: [],
          lora_words: {},
          runs: []
        )
          super()
          @last_seed = last_seed
          @fold_states = fold_states
          @url = url
          @values = values
          @errors = errors
          @lora_options = lora_options
          @lora_words = lora_words
          @runs = runs
          @rail_url = rail_url
        end

        def view_template
          render Components::Kit::PageShell.new(title: 'Fenix') do
            render Components::Kit::RailLayout.new(
              rail: rail,
              main: Components::Kit::Form.new(
                spec: Comfy::FormSpec::T2I,
                values: @values,
                url: @url,
                last_seed: @last_seed,
                fold_states: @fold_states,
                errors: @errors,
                scope: 't2i',
                reset_url: '/t2i/runs/reset',
                lora_options: @lora_options,
                lora_words: @lora_words,
              ),
            )
            render Components::Kit::Lightbox.new
          end
        end

        private

        # The rail's entries: plain data the kit renders — the page maps
        # the record (status to tone, idea to a short label) once here.
        def rail
          Components::Kit::RunRail.new(entries: RunRailEntries.for(@runs), url: @rail_url)
        end
      end
    end
  end
end
