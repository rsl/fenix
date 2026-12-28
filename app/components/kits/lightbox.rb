# frozen_string_literal: true

module Components
  module Kits
    # The lightbox: one dialog per page — an empty viewer pane and sidebar
    # the controller fills by fetching the run's lightbox fragment on
    # open. Pages compose it; rail rows (or anything carrying
    # data-lightbox-url) open it. The dialog element owns ESC natively;
    # the controller adds backdrop-click close.
    class Lightbox < Base
      def view_template
        # Phlex's bare tag takes the element name as a symbol — the
        # TagBuilder-style tag.dialog isn't available here (see RunRail).
        # rubocop:disable-next Rails/ContentTag -- Phlex tag, not TagBuilder
        tag(
          :dialog,
          class: 'kit-lightbox',
          data: { controller: 'kit--lightbox' },
        ) do
          div(class: 'kit-lightbox-inner') do
            viewer
            sidebar
            close_chip
          end
        end
      end

      private

      # The chrome is structure only — the controller fills the stage and
      # sidebar by fetching the run's fragment on open.
      def viewer
        div(class: 'kit-lightbox-viewer', data: { kit__lightbox_target: 'viewer' }) do
          button(
            class: 'kit-lightbox-nav kit-lightbox-nav-prev', type: 'button',
            aria_label: 'Previous run', data: { action: 'kit--lightbox#previous' },
          ) { '‹' }
          div(class: 'kit-lightbox-stage', data: { kit__lightbox_target: 'stage' })
          button(
            class: 'kit-lightbox-nav kit-lightbox-nav-next', type: 'button',
            aria_label: 'Next run', data: { action: 'kit--lightbox#next' },
          ) { '›' }
        end
      end

      def sidebar
        aside(class: 'kit-lightbox-sidebar', data: { kit__lightbox_target: 'sidebar' })
      end

      def close_chip
        button(
          class: 'kit-lightbox-close', type: 'button',
          aria_label: 'Close', data: { action: 'kit--lightbox#close' },
        ) { '✕' }
      end
    end
  end
end
