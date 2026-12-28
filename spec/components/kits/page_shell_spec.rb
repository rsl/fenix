# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kits::PageShell do
  # A bare controller's view context, with a real request attached — the CSP
  # meta tag reads the request's content-security policy.
  let(:view_context) do
    controller = Class.new(ActionController::Base).new
    controller.set_request!(ActionDispatch::TestRequest.create)
    controller.set_response!(ActionDispatch::Response.new)
    controller.view_context
  end

  it 'lands the title prop in the title tag' do
    shell = described_class.new(title: 'Run 42').render_in(view_context)

    expect(Nokogiri::HTML(shell).at('title').text).to eq('Run 42')
  end

  it 'links the tailwind stylesheet with turbo tracking' do
    shell = described_class.new.render_in(view_context)
    link = Nokogiri::HTML(shell).css('link[rel="stylesheet"]').find { |candidate| candidate['href'].include?('tailwind') }

    expect(link['data-turbo-track']).to eq('reload')
  end

  it 'emits the importmap tags' do
    shell = described_class.new.render_in(view_context)

    expect(Nokogiri::HTML(shell).at('script[type="importmap"]')).not_to be_nil
  end

  it 'serves the favicon set from the declared sources' do
    shell = described_class.new.render_in(view_context)
    document = Nokogiri::HTML(shell)

    expect(document.css('link[rel="icon"]').map { |link| [link['href'], link['type']] })
      .to eq([['/icon.png', 'image/png'], ['/icon.svg', 'image/svg+xml']])
    expect(document.at('link[rel="apple-touch-icon"]')['href']).to eq('/icon.png')
  end
end
