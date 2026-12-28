# frozen_string_literal: true

module Components
  module Kits
    # The run rail: recent runs as live rows inside one self-refreshing
    # turbo frame. Entries are plain data — { id:, label:, status:, tone:,
    # href:, duration: } — mapped by the page; the kit renders structure
    # only. The kit--run-rail controller subscribes to the rail's signal
    # stream and reloads this frame on every fact, so each paint comes
    # from the record — the truth — never from client state. The reload
    # response renders with url: nil — a response frame that re-declares
    # src re-triggers the eager load and empties the frame (verified live
    # 2026-12-13); the live frame keeps its own src.
    class RunRail < Base
      def initialize(entries:, url: nil, slot: nil, notice: nil, clear_url: nil)
        super()
        @entries = entries
        @url = url
        @slot = slot
        @notice = notice
        @clear_url = clear_url
      end

      def view_template
        # The wrapper owns the refreshing state — the status line and the
        # frame survive a frame reload (the reload replaces only the
        # frame's contents); the controller toggles is-refreshing on the
        # wrapper while a reload is in flight.
        div(class: 'kit-run-rail-region', data: { controller: 'kit--run-rail' }) do
          span(class: 'kit-run-rail-refreshing') { 'refreshing…' }
          frame
        end
      end

      private

      # Phlex's tag, not the TagBuilder this cop points at — the kit
      # renders bare (specs, no view context) and the builder needs one.
      # rubocop:disable-next Rails/ContentTag -- Phlex tag, not TagBuilder
      def frame
        tag(
          :'turbo-frame',
          id: 'run-rail',
          src: @url,
          class: 'kit-run-rail',
          data: { kit__run_rail_target: 'frame' },
        ) do
          render ClearControl.new(url: @clear_url) if @clear_url
          render @notice if @notice
          render @slot if @slot
          entries_or_empty
        end
      end

      def entries_or_empty
        if @entries.empty?
          p(class: 'kit-run-rail-empty') { 'No runs yet' }
        else
          div(class: 'kit-run-rail-grid') { @entries.each { |entry| tile(entry) } }
        end
      end

      # The strip: chimera's two-column square tiles — the thumbnail is
      # the row, prominence first. Four faces: done shows the image with
      # the run id in its corner — the queue's order verifiable by eye;
      # running fills the square with a CSS hold-flicker behind the
      # status; queued and failed render dashed quiet. The caption line
      # carries the run's prompt at 90 chars over two clamped lines, the
      # elapsed time, and the hover-revealed copy chip that hands the full
      # prompt to the clipboard.
      def tile(entry)
        div(class: "kit-run-tile kit-run-tile-#{ entry[:face] }") do
          tile_link(entry)
          tile_caption(entry)
        end
      end

      # A link inside a turbo-frame navigates the frame; with JS the
      # lightbox controller capture-intercepts and opens the dialog
      # instead — the href stays as the no-JS fallback.
      def tile_link(entry)
        a(
          class: 'kit-run-tile-link',
          href: entry[:href],
          aria: { label: entry[:prompt] },
          data: { turbo_frame: '_top', lightbox_url: entry[:lightbox_url] },
        ) { media(entry) }
      end

      def tile_caption(entry)
        prompt = entry[:prompt]
        div(class: 'kit-run-tile-caption') do
          p(class: 'kit-run-tile-prompt') { prompt.truncate(90) }
          span(class: 'kit-run-tile-duration') { entry[:duration] }
          render CopyChip.new(text: prompt) if prompt.present?
        end
      end

      # The square wears the face: the real downsized output, or the
      # empty square whose dashed / flicker styling comes from the tile
      # face class — the badge centered inside tells the status either
      # way (chimera's status word on the hold screen).
      def media(entry)
        span(class: 'kit-run-tile-media') do
          if entry[:thumb]
            img(src: entry[:thumb], alt: '')
            span(class: 'kit-run-tile-row-id') { "##{ entry[:id] }" }
          else
            render Badge.new(label: entry[:status], tone: entry[:tone])
          end
        end
      end
    end
  end
end
