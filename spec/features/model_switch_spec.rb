# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Switching the t2i model', type: :feature do
  before { allow(Comfy::LoraLibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'selects a checkpoint model and resets the sampler tail to its voice' do
    visit '/t2i?model=homosimile_naixl'

    # The sampler tail rides in the Settings fold, closed by default and
    # JS-only to open — the assertions are about the rendered values, so
    # they look past fold visibility.
    expect(page).to have_select('Model', selected: 'HomoSimile NAI XL')
    expect(page).to have_field('Steps', with: '28', visible: :all)
    expect(page).to have_select('Sampler', selected: 'DPM++ 2M', visible: :all)
    expect(page).to have_select('Scheduler', selected: 'Karras', visible: :all)
  end

  it 'hides the shift knob for a voiceless model' do
    visit '/t2i?model=homosimile_naixl'

    expect(page).not_to have_field('Shift', visible: :all)
  end

  it 'keeps the shift knob for a model whose preset declares a voice' do
    visit '/t2i?model=krea_2'

    expect(page).to have_field('Shift', with: '0.9', visible: :all)
  end

  it 'persists the switch — the draft is the only truth, a bare visit renders it' do
    visit '/t2i?model=arthemy_western_art'
    visit '/t2i'

    expect(page).to have_select('Model', selected: 'Arthemy Western Art')
    expect(page).not_to have_field('Shift', visible: :all)
  end

  it 'leaves the draft untouched on an unknown model name' do
    visit '/t2i?model=bogus'

    expect(page).to have_select('Model', selected: 'Krea 2')
  end

  it 'switches models from the select — the controller visits with the picked model', js: true do
    visit '/t2i'

    select 'HomoSimile NAI XL', from: 'Model'

    expect(page).to have_select('Model', selected: 'HomoSimile NAI XL')
    expect(page).to have_field('Steps', with: '28', visible: :all)
    expect(page).to have_select('Sampler', selected: 'DPM++ 2M', visible: :all)
  end
end