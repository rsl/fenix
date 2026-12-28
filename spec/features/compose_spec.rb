# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Composing a t2i run', :js, type: :feature do
  before { allow(Comfy::LoRALibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'remembers an opened fold across a reload — the cookie the server also reads' do
    visit '/t2i'
    expect(page).not_to have_field('Steps', with: '20')

    find('.kit-fold-trigger', text: /Settings/i).click
    expect(page).to have_field('Steps', with: '20')

    visit '/t2i'
    expect(page).to have_field('Steps', with: '20')
  end
end
