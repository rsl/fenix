# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kits::ToggleCell do
  subject(:fragment) do
    Nokogiri::HTML.fragment(
      described_class.new(title: 'Sharpening', name: 'sharpen_on', checked: checked) { 'inline knobs' }.call,
    )
  end

  context 'when checked' do
    let(:checked) { true }

    it 'carries the hidden off field and a checked true box — the submit always posts the state' do
      expect(fragment.at('input[type=hidden][name=sharpen_on]')['value']).to eq('false')
      box = fragment.at('input[type=checkbox][name=sharpen_on]')

      expect(box['value']).to eq('true')
      expect(box['checked']).to eq('checked')
    end

    it 'renders undimmed, with the title as the flip trigger and the knobs inline' do
      expect(fragment.at('.kit-toggle-cell')[:class]).not_to include('is-off')
      expect(fragment.at('.kit-toggle-cell-title')['data-action']).to eq('kit--toggle-cell#toggle')
      expect(fragment.at('.kit-toggle-cell-knobs').text).to include('inline knobs')
    end
  end

  context 'when unchecked' do
    let(:checked) { false }

    it 'renders an unchecked box and dims the cell with the off class' do
      expect(fragment.at('input[type=checkbox]')['checked']).to be_nil
      expect(fragment.at('.kit-toggle-cell')[:class]).to include('is-off')
    end
  end
end
