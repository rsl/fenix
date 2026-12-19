# frozen_string_literal: true

module Components
  module Kit
    # The loose-LoRA list: one LoraChipCell per entry in run order, an
    # add affordance over the model's library options, and the trigger
    # chips — every trained phrase of the ACTIVE loras, all off by
    # default (chimera's rule); toggled phrases post as triggers[].
    # The Stimulus controller (kit--lora-list) owns adding cells, the
    # confirm-gated removal, and syncing the trigger chips when the
    # active set changes; the meter behavior lives on the cell.
    class LoraList < Base
      def initialize(entries:, options:, words:, on_phrases: [], errors: [])
        super()
        @entries = entries
        @options = options
        @words = words
        @on_phrases = on_phrases
        @errors = errors
      end

      def view_template
        div(
          class: 'kit-lora-list',
          data: {
            controller: 'kit--lora-list',
            kit__lora_list_options_value: options_json,
            kit__lora_list_words_value: words_json,
          },
        ) do
          error_notes
          render_rows
          render_add
          render_trigger_chips
        end
      end

      private

      def render_rows
        div(class: 'kit-lora-rows', data: { kit__lora_list_target: 'rows' }) do
          @entries.each do |entry|
            render LoraChipCell.new(
              name: entry[:name],
              display: display_for(entry[:name]),
              active: entry[:active],
              strength: entry[:strength],
            )
          end
        end
      end

      def render_add
        return if @options.empty?

        div(class: 'kit-lora-add') do
          select(
            class: 'kit-lora-add-select',
            aria: { label: 'LoRA to add' },
            data: { kit__lora_list_target: 'addSelect' },
          ) do
            @options.each do |option|
              option(value: option[:name]) { option[:display] }
            end
          end
          button(
            type: 'button',
            class: 'kit-lora-add-button',
            data: { action: 'click->kit--lora-list#add' },
          ) { 'Add' }
        end
      end

      # The trigger chips: phrases offered by the currently-active
      # entries' trained words, each a checkbox posting triggers[]. All
      # off unless the run's values say otherwise; the controller
      # re-syncs this block when the active set changes.
      def render_trigger_chips
        phrases = @entries.select { |entry| entry[:active] }.flat_map { |entry| @words[entry[:name]] || [] }.uniq
        return if phrases.empty?

        div(class: 'kit-lora-triggers', data: { kit__lora_list_target: 'triggers' }) do
          phrases.each { |phrase| trigger_chip(phrase) }
        end
      end

      def trigger_chip(phrase)
        label(class: 'kit-lora-trigger') do
          input(
            type: 'checkbox',
            name: 'triggers[]',
            value: phrase,
            checked: @on_phrases.include?(phrase),
            data: { action: 'change->kit--lora-list#triggersChanged' },
          )
          span { phrase }
        end
      end

      def error_notes
        @errors.each do |message|
          p(class: 'kit-lora-error') { message }
        end
      end

      def display_for(name)
        @options.detect { |option| option[:name] == name }&.fetch(:display) || name
      end

      def options_json
        JSON.generate(@options.map { |option| { name: option[:name], display: option[:display] } })
      end

      # The name → trained-phrases map the list controller re-syncs the
      # trigger chips from when the active set changes client-side.
      def words_json
        JSON.generate(@words)
      end
    end
  end
end
