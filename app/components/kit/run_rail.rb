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
      def initialize(entries:, url: nil)
        super()
        @entries = entries
        @url = url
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
          if @entries.empty?
            p(class: 'kit-run-rail-empty') { 'No runs yet' }
          else
            @entries.each { |entry| row(entry) }
          end
        end
      end

      private

      def row(entry)
        a(
          class: 'kit-run-rail-row',
          href: entry[:href],
          # A link inside a turbo-frame navigates the frame; with JS the
          # lightbox controller capture-intercepts and opens the dialog
          # instead — the href stays as the no-JS fallback.
          data: { kit__run_rail_target: 'row', turbo_frame: '_top', lightbox_url: entry[:lightbox_url] },
        ) do
          if entry[:thumb]
            img(class: 'kit-run-rail-thumb', src: entry[:thumb], alt: '')
          else
            span(class: 'kit-run-rail-thumb kit-run-rail-thumb-empty')
          end
          render Badge.new(label: entry[:status], tone: entry[:tone])
          span(class: 'kit-run-rail-label') { entry[:label] }
          span(class: 'kit-run-rail-duration') { entry[:duration] }
        end
      end
    end
  end
end
