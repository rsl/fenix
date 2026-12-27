# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The seed controls', :js, type: :feature do
  before { allow(Comfy::LoraLibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'rolls a fresh seed, clears it, and reuses the last run seed' do
    create_run(base_prompt: 'the last run', seed: '12345')

    visit '/t2i'
    find('.kit-fold-trigger', text: /Settings/i).click
    seed = find('#knob_seed')

    find('button[data-action="kit--seed#reuse"]').click
    expect(seed.value).to eq('12345')

    find('button[data-action="kit--seed#random"]').click
    expect(seed.value).to match(/\A\d+\z/)
    expect(seed.value).not_to eq('12345')

    find('button[data-action="kit--seed#clear"]').click
    expect(seed.value).to eq('')
  end
end
