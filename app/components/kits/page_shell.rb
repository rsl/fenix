# frozen_string_literal: true

module Components
  module Kits
    class PageShell < Base
      include Phlex::Rails::Helpers::CSRFMetaTags
      include Phlex::Rails::Helpers::CSPMetaTag
      include Phlex::Rails::Helpers::StyleSheetLinkTag
      include Phlex::Rails::Helpers::JavaScriptImportmapTags

      NAV_LINKS = [
        ['/t2i', 't2i'],
        ['/families', 'families'],
        ['/models', 'models'],
      ].freeze

      def self.favicon_sources
        [
          ['/icon.png', 'image/png'],
          ['/icon.svg', 'image/svg+xml'],
        ]
      end

      def initialize(title: 'Fenix')
        super()
        @title = title
      end

      def view_template(&block)
        doctype
        html(lang: 'en') do
          render_head
          render_body(&block)
        end
      end

      private

      def render_head
        title { @title }
        render_meta
        render_favicons
        render_assets
      end

      def render_meta
        meta(name: 'viewport', content: 'width=device-width,initial-scale=1')
        meta(name: 'apple-mobile-web-app-capable', content: 'yes')
        meta(name: 'application-name', content: 'Fenix')
        meta(name: 'mobile-web-app-capable', content: 'yes')
        csrf_meta_tags
        csp_meta_tag
      end

      def render_favicons
        self.class.favicon_sources.each do |href, type|
          link(rel: 'icon', href: href, type: type)
        end
        link(rel: 'apple-touch-icon', href: '/icon.png')
      end

      def render_assets
        # The PWA manifest link stays disabled until the manifest ships (route included).
        stylesheet_link_tag 'tailwind', 'data-turbo-track': 'reload'
        javascript_importmap_tags
      end

      def render_body(&block)
        body(class: 'kit-shell') do
          render_chrome
          main(class: 'kit-shell-main', &block)
        end
      end

      def render_chrome
        header(class: 'kit-shell-header') do
          h1(class: 'kit-brand') { 'fenix' }
          render_nav
        end
      end

      def render_nav
        nav(class: 'kit-shell-nav') do
          NAV_LINKS.each do |href, label|
            a(class: 'kit-shell-nav-link', href: href) { label }
          end
        end
      end
    end
  end
end
