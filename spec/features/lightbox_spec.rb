# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The run lightbox', :js, type: :feature do
  before { allow(Comfy::LoraLibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  # A finished run with its final image attached — the rail tile shows the
  # thumbnail, the lightbox the full blob.
  def finished_run(prompt, seed: nil)
    run = create_run(base_prompt: prompt, seed: seed)
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)
    run.transition_to!(:done)
    attach_output_image(run)
    run
  end

  it 'opens from a rail tile, steps through the neighbors, and closes' do
    older = finished_run('the older run')
    newer = finished_run('the newer run')

    visit '/t2i'
    find(".kit-run-tile-link[href='/t2i/runs/#{ newer.id }']").click

    within('.kit-lightbox') do
      expect(page).to have_content("##{ newer.id }")
      expect(page).to have_content('the newer run')
      expect(page).to have_selector('img.kit-lightbox-image')
    end
    expect(page).to have_current_path("/t2i/runs/#{ newer.id }")

    find('.kit-lightbox-nav-next').click
    within('.kit-lightbox') { expect(page).to have_content("##{ older.id }") }
    expect(page).to have_current_path("/t2i/runs/#{ older.id }")

    find('.kit-lightbox-nav-prev').click
    within('.kit-lightbox') { expect(page).to have_content("##{ newer.id }") }

    find('.kit-lightbox-close').click
    expect(page).not_to have_selector('.kit-lightbox[open]')
    expect(page).to have_current_path('/t2i')
  end

  it 'opens straight from the run address on a cold load' do
    run = finished_run('cold load')

    visit "/t2i/runs/#{ run.id }"

    within('.kit-lightbox') do
      expect(page).to have_content("##{ run.id }")
      expect(page).to have_selector('img.kit-lightbox-image')
    end
  end

  it 'shows the placeholder for a run with no output yet' do
    run = create_run(base_prompt: 'still queued')

    visit '/t2i'
    find(".kit-run-tile-link[href='/t2i/runs/#{ run.id }']").click

    within('.kit-lightbox') { expect(page).to have_content('No output yet') }
  end
end
