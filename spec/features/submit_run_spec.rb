# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Submitting a t2i run', :js, type: :feature do
  before { allow(Comfy::LoRALibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'fills the form across folds and lands the queued run with its knobs on the rail' do
    visit '/t2i'
    fill_in 'Idea', with: 'a lighthouse in fog'
    find('.kit-fold-trigger', text: /Settings/i).click
    fill_in 'Steps', with: '32'
    select 'DPM++ 2M', from: 'Sampler'
    find('button[data-action="kit--seed#random"]').click
    seed = find('#knob_seed').value

    click_button 'Submit'

    expect(page).to have_current_path('/t2i')
    run = Comfy::Run.order(:id).last
    expect(run).to be_queued
    expect(run.base_prompt).to eq('a lighthouse in fog')
    expect(run.params.steps).to eq(32)
    expect(run.params.sampler_name).to eq('dpmpp_2m')
    expect(run.seed).to eq(seed)

    expect(find('.kit-run-tile')['class']).to include('kit-run-tile-queued')
    expect(page).to have_selector('.kit-run-tile-prompt', text: 'a lighthouse in fog')

    find(".kit-run-tile-link[href='/t2i/runs/#{ run.id }']").click
    within('.kit-lightbox') { expect(page).to have_content('No output yet') }
  end

  it 'bounces a blank idea with the error inline and keeps the typed values' do
    visit '/t2i'
    find('.kit-fold-trigger', text: /Settings/i).click
    fill_in 'Steps', with: '42'

    click_button 'Submit'

    expect(page).to have_current_path('/t2i')
    expect(page).to have_selector('.kit-knob-error', text: "can't be blank")
    expect(page).to have_field('Steps', with: '42')
    expect(Comfy::Run.count).to eq(0)

    visit '/t2i'
    expect(page).to have_field('Steps', with: '42')
  end

  it 'completes through the stubbed box and the done tile opens the lightbox' do
    allow(Comfy::Clients).to receive(:submit).and_return('pid-1')
    allow(Comfy::Clients).to receive(:history).and_return(
      'pid-1' => {
        'status' => { 'status_str' => 'success', 'completed' => true },
        'outputs' => { '9' => { 'images' => [{ 'filename' => 'frame.png' }] } },
      },
    )
    allow(Comfy::BoxListener).to receive(:store_history_outputs) do |run, _entry|
      attach_output_image(run, node_id: '9')
    end
    allow(Pipelines::Breakers).to receive_messages(check_dispatch!: nil, record_success: nil)

    visit '/t2i'
    fill_in 'Idea', with: 'a lighthouse in fog'
    click_button 'Submit'

    run = Comfy::Run.order(:id).last
    Comfy::RunJob.perform_now(run)
    expect(run.reload).to be_done

    visit '/t2i'
    expect(find('.kit-run-tile')['class']).to include('kit-run-tile-done')
    find(".kit-run-tile-link[href='/t2i/runs/#{ run.id }']").click

    within('.kit-lightbox') do
      expect(page).to have_selector('img.kit-lightbox-image')
      expect(page).to have_content('a lighthouse in fog')
    end
  end
end
