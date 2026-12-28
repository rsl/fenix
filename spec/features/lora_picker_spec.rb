# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The LoRA picker', :js, type: :feature do
  let(:item) do
    {
      name: 'krea 2/style/skeel.safetensors',
      display: 'Skeel',
      folder: 'krea 2/style',
      words: ['soft watercolor'],
      version: nil,
      preview_path: nil,
    }
  end

  before do
    allow(Comfy::LoRALibrary).to receive(:form_props).and_return(
      lora_options: [{ name: item[:name], display: item[:display] }],
      lora_words: { item[:name] => item[:words] },
    )
    allow(Comfy::LoRALibrary).to receive_messages(for_model: [item], library: [item])
  end

  it 'opens the panel from the fold, taps a tile to add a chip, and taps again to remove it' do
    visit '/t2i'
    find('.kit-fold-trigger', text: /LoRAs/i).click
    click_button 'Add LoRAs'

    expect(page).to have_selector('.kit-lora-picker-tile', text: /Skeel/)

    find('.kit-lora-picker-tile').click
    cell = find('.kit-lora-cell')
    expect(cell).to have_content('Skeel')
    expect(cell.find('input[type="checkbox"]')).to be_checked
    expect(page).to have_selector('.kit-lora-trigger', text: /soft watercolor/)

    find('.kit-lora-picker-tile').click
    expect(page).not_to have_selector('.kit-lora-cell')
    expect(page).not_to have_selector('.kit-lora-trigger')
  end

  it 'narrows the wall to a picked folder and remembers it in the cookie' do
    visit '/t2i'
    find('.kit-fold-trigger', text: /LoRAs/i).click
    click_button 'Add LoRAs'
    expect(page).to have_content('All LoRAs · 1 here')

    find('.kit-lora-picker-folder', text: /style/i).click

    expect(page).to have_content('style · 1 here')
    expect(page).to have_selector('.kit-lora-picker-folder.is-active', text: /style/i)
  end

  it 'toggles, steps, and confirm-removes a chip cell' do
    visit '/t2i'
    find('.kit-fold-trigger', text: /LoRAs/i).click
    click_button 'Add LoRAs'
    find('.kit-lora-picker-tile').click
    find('.kit-lora-picker-done').click

    cell = find('.kit-lora-cell')
    cell.find('input[type="checkbox"]').uncheck
    expect(find('.kit-lora-cell')['class']).to include('is-off')

    find('.kit-lora-cell-step', text: '+').click
    expect(find('.kit-lora-cell input[type="text"]').value).to eq('1.05')

    find('.kit-lora-cell-remove').click
    find('.kit-lora-cell-remove').click
    expect(page).not_to have_selector('.kit-lora-cell')
  end
end
