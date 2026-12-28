# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kits::Fold do
  it 'renders the trigger and content targets the fold controller binds to' do
    fold = Nokogiri::HTML.fragment(described_class.new(label: 'Dimensions') { 'the content' }.call)

    expect(fold.at('section.kit-fold')['data-controller']).to eq('kit--fold')
    expect(fold.at('button.kit-fold-trigger')['data-action']).to eq('kit--fold#toggle')
    expect(fold.at('button.kit-fold-trigger')['type']).to eq('button')
    expect(fold.at('button.kit-fold-trigger').text).to eq('Dimensions')
    expect(fold.at('.kit-fold-content')['data-kit--fold-target']).to eq('content')
    expect(fold.at('.kit-fold-content').text).to eq('the content')
  end

  it 'renders closed by default with the content hidden' do
    fold = Nokogiri::HTML.fragment(described_class.new(label: 'Dimensions') { 'the content' }.call)

    expect(fold.at('button.kit-fold-trigger')['aria-expanded']).to eq('false')
    expect(fold.at('.kit-fold-content').key?('hidden')).to be(true)
  end

  it 'renders an open fold expanded with the content visible' do
    fold = Nokogiri::HTML.fragment(described_class.new(label: 'Dimensions', open: true) { 'the content' }.call)

    expect(fold.at('button.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(fold.at('.kit-fold-content').key?('hidden')).to be(false)
  end
end
