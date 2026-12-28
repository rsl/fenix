# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Clearing the waiting runs', type: :feature do
  before { allow(Comfy::LoRALibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  def run_in(status)
    run = create_run
    run.transition_to!(status) unless status == 'queued'
    run
  end

  it 'shows the clear control only while a waiting run exists' do
    visit '/t2i'
    expect(page).not_to have_css('.kit-clear-control')

    create_run
    visit '/t2i'
    expect(page).to have_css('.kit-clear-control')
  end

  it 'clears on the button — waiting runs tombstone, the in-flight one stays' do
    queued = create_run
    paused = run_in('pending')
    working = run_in('rendering')

    visit '/t2i'
    click_button 'Clear'

    expect(page).to have_css('.kit-clear-control', count: 0)
    expect(queued.reload).to be_discarded
    expect(paused.reload).to be_discarded
    expect(working.reload).not_to be_discarded
  end
end