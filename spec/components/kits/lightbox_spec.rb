# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kits::Lightbox do
  def fragment
    Nokogiri::HTML.fragment(described_class.new.call)
  end

  it 'is one empty dialog — shaded stage between the chevrons, sidebar for the controller to fill' do
    dialog = fragment.at('dialog.kit-lightbox')

    expect(dialog['data-controller']).to eq('kit--lightbox')
    expect(dialog.at('[data-kit--lightbox-target=stage]').text).to be_blank
    expect(dialog.at('[data-kit--lightbox-target=sidebar]').text).to be_blank
  end

  it 'carries previous and next triggers outside the swappable stage, and a close chip' do
    dialog = fragment.at('dialog.kit-lightbox')

    expect(dialog.at('.kit-lightbox-nav-prev')['data-action']).to eq('kit--lightbox#previous')
    expect(dialog.at('.kit-lightbox-nav-next')['data-action']).to eq('kit--lightbox#next')
    expect(dialog.at('.kit-lightbox-close')['data-action']).to eq('kit--lightbox#close')
    expect(dialog.at('[data-kit--lightbox-target=stage] .kit-lightbox-nav')).to be_nil
  end
end
