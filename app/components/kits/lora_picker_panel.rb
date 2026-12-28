# frozen_string_literal: true

module Components
  module Kits
    # The picker's panel fragment: header, folder sidebar, preview wall,
    # and footer — rendered server-side per folder pick and swapped into
    # the dialog by the picker controller. Tiles render resting; the
    # controller paints the In Mix / added states from the form's cells
    # after the swap. Folders are plain data — { name:, label:, count:,
    # hot: } — and items are { name:, display:, preview_url:, words:,
    # version: }.
    class LoRAPickerPanel < Base
      # :reek:BooleanParameter -- availability is a boolean fact of the
      # library the endpoint fetched; the panel renders its absence.
      def initialize(folders:, items:, total:, active_folder: nil, available: true)
        super()
        @folders = folders
        @items = items
        @total = total
        @active_folder = active_folder
        @available = available
      end

      def view_template
        header_row
        body
        footer_row
      end

      private

      def header_row
        header(class: 'kit-lora-picker-header') do
          h2(class: 'kit-lora-picker-title') { 'Add LoRAs' }
          span(class: 'kit-lora-picker-scope') { scope_label }
          button(
            type: 'button',
            class: 'kit-lora-picker-close',
            title: 'Back to the run',
            aria: { label: 'Close' },
            data: { action: 'click->kit--lora-picker#close' },
          ) { '×' }
        end
      end

      def scope_label
        if @active_folder
          folder = @folders.detect { |candidate| candidate[:name] == @active_folder }
          "#{ folder&.fetch(:label) || @active_folder } · #{ @items.size } here"
        else
          "All LoRAs · #{ @total } here"
        end
      end

      def body
        div(class: 'kit-lora-picker-body') do
          sidebar
          previews
        end
      end

      def sidebar
        nav(class: 'kit-lora-picker-sidebar') do
          folder_row(name: '', label: 'all loras', count: @total, active: @active_folder.blank?, hot: false)
          @folders.each do |folder|
            folder_row(
              name: folder[:name],
              label: folder[:label],
              count: folder[:count],
              active: folder[:name] == @active_folder,
              hot: folder[:hot],
            )
          end
        end
      end

      # :reek:ControlParameter -- the arguments pick the variant — the
      # caller owns the decision.
      def folder_row(name:, label:, count:, active:, hot:)
        button(
          type: 'button',
          class: active ? 'kit-lora-picker-folder is-active' : 'kit-lora-picker-folder',
          data: { action: 'click->kit--lora-picker#pickFolder', folder: name },
        ) do
          span(class: 'kit-lora-picker-hot') if hot
          span(class: 'kit-lora-picker-folder-label') { label }
          span(class: 'kit-lora-picker-folder-count') { count.to_s }
        end
      end

      def previews
        div(class: 'kit-lora-picker-previews') do
          if !@available
            p(class: 'kit-lora-picker-empty') { 'Library unreachable — is the box up?' }
          elsif @items.empty?
            p(class: 'kit-lora-picker-empty') { 'No LoRAs here' }
          else
            div(class: 'kit-lora-picker-grid') { @items.each { |item| tile(item) } }
          end
        end
      end

      # One preview card. State faces (added, in mix) ride the tile's
      # classes — the controller toggles is-added / is-in-mix and the CSS
      # picks the badge and caption face.
      def tile(item)
        button(
          type: 'button',
          class: 'kit-lora-picker-tile',
          data: { action: 'click->kit--lora-picker#tap', lora_name: item[:name] },
        ) do
          tile_media(item)
          tile_caption(item)
        end
      end

      def tile_media(item)
        span(class: 'kit-lora-picker-tile-media') do
          tile_preview(item)
          tile_badges(item)
        end
      end

      def tile_preview(item)
        if item[:preview_url]
          img(class: 'kit-lora-picker-tile-preview', src: item[:preview_url], alt: '', loading: 'lazy')
        else
          span(class: 'kit-lora-picker-tile-no-preview') { 'NO PREVIEW' }
        end
      end

      def tile_badges(item)
        span(class: 'kit-lora-picker-tile-trigger') { 'TRG' } if item[:words]
        span(class: 'kit-lora-picker-tile-badge kit-lora-picker-tile-badge-add') { '+' }
        span(class: 'kit-lora-picker-tile-badge kit-lora-picker-tile-badge-added') { '✓' }
      end

      def tile_caption(item)
        span(class: 'kit-lora-picker-tile-caption') do
          span(class: 'kit-lora-picker-tile-name') { item[:display] }
          tile_caption_meta(item)
        end
      end

      def tile_caption_meta(item)
        span(class: 'kit-lora-picker-tile-version') { item[:version] } if item[:version]
        span(class: 'kit-lora-picker-tile-state-added') { '1.0' }
        span(class: 'kit-lora-picker-tile-state-mix') { 'In Mix' }
      end

      def footer_row
        footer(class: 'kit-lora-picker-footer') do
          span(class: 'kit-lora-picker-hint') { 'tap a lora to add · tap again to remove · live to the form behind' }
          span(class: 'kit-lora-picker-count')
          button(
            type: 'button',
            class: 'kit-lora-picker-done',
            data: { action: 'click->kit--lora-picker#close' },
          ) { 'Done' }
        end
      end
    end
  end
end
