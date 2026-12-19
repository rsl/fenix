# frozen_string_literal: true

module Components
  module Kit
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
      def initialize(entries:, url: nil, slot: nil, notice: nil)
        super()
        @entries = entries
        @url = url
        @slot = slot
        @notice = notice
      end

      def view_template
        # Phlex's tag, not the TagBuilder this cop points at — the kit
        # renders bare (specs, no view context) and the builder needs one.
        # rubocop:disable-next Rails/ContentTag -- Phlex tag, not TagBuilder
        tag(
          :'turbo-frame',
          id: 'run-rail',
          src: @url,
          class: 'kit-run-rail',
          data: { controller: 'kit--run-rail' },
        ) do
          render @notice if @notice
          render @slot if @slot
          if @entries.empty?
            p(class: 'kit-run-rail-empty') { 'No runs yet' }
          else
            div(class: 'kit-run-rail-grid') { @entries.each { |entry| tile(entry) } }
          end
        end
      end

      private

      # The strip: chimera's two-column square tiles — the thumbnail is
      # the row, prominence first. Four faces: done shows the image with
      # the run id in its corner — the queue's order verifiable by eye;
      # running fills the square with a CSS hold-flicker behind the
      # status; queued and failed render dashed quiet. The caption line
      # carries the idea and the elapsed time.
      def tile(entry)
        a(
          class: "kit-run-tile kit-run-tile-#{ entry[:face] }",
          href: entry[:href],
          # A link inside a turbo-frame navigates the frame; with JS the
          # lightbox controller capture-intercepts and opens the dialog
          # instead — the href stays as the no-JS fallback.
          data: { kit__run_rail_target: 'row', turbo_frame: '_top', lightbox_url: entry[:lightbox_url] },
        ) do
          media(entry)
          span(class: 'kit-run-tile-caption') do
            span(class: 'kit-run-tile-label') { entry[:label] }
            span(class: 'kit-run-tile-duration') { entry[:duration] }
          end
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
