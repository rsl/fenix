# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kits::LoRAList do
  let(:options) do
    [
      { name: 'krea 2/style/skeel.safetensors', display: 'Skeel' },
      { name: 'krea 2/character/he who burns.safetensors', display: 'He Who Burns' },
    ]
  end
  let(:words) { { 'krea 2/style/skeel.safetensors' => %w[skeel style ohms] } }
  let(:entries) do
    [
      { name: 'krea 2/style/skeel.safetensors', active: true, strength: 1.0 },
      { name: 'krea 2/character/he who burns.safetensors', active: false, strength: 0.5 },
    ]
  end

  def fragment
    Nokogiri::HTML.fragment(described_class.new(entries: entries, options: options, words: words, on_phrases: ['ohms']).call)
  end

  it 'renders one chip cell per entry in run order' do
    cells = fragment.css('.kit-lora-cell')

    expect(cells.count).to eq(2)
    expect(cells.first.at('input[type=checkbox]')['name']).to eq('loras[krea 2/style/skeel.safetensors][active]')
    expect(cells.first.at('input[type=checkbox]')['checked']).to be_truthy
    expect(cells.first.at('.kit-lora-cell-strength')['value']).to eq('1')
    expect(cells.last.at('input[type=checkbox]')['checked']).to be_nil
    expect(cells.last['class']).to include('is-off')
  end

  it 'carries the meter strip and the gated remove on each cell' do
    cell = fragment.css('.kit-lora-cell').first

    expect(cell.css('.kit-meter-seg').count).to eq(10)
    expect(cell.css('.kit-meter-seg.is-lit').count).to eq(10)
    expect(cell.at('.kit-lora-cell-remove')).to be_present
  end

  it 'offers the picker trigger over the library options' do
    picker = fragment.at('.kit-lora-picker')

    expect(picker.at('.kit-lora-picker-trigger').text).to eq('Add LoRAs')
    expect(picker.at('dialog.kit-lora-picker-dialog')).to be_present
  end

  it 'renders trigger chips for the active entries trained words, on-phrases checked' do
    chips = fragment.css('.kit-lora-trigger')

    expect(chips.count).to eq(3)
    checked = chips.select { |chip| chip.at('input')['checked'] }
    expect(checked.map { |chip| chip.at('input')['value'] }).to eq(['ohms'])
    expect(chips.first.at('input')['name']).to eq('triggers[]')
  end

  it 'renders the picker away when the library is unreachable' do
    bare = Nokogiri::HTML.fragment(described_class.new(entries: [], options: [], words: {}).call)

    expect(bare.at('.kit-lora-picker')).to be_nil
    expect(bare.at('.kit-lora-rows')).to be_present
  end
end
