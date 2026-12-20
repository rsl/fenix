# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kit::RunRail do
  let(:entries) do
    [
      { id: 7, face: :running, prompt: 'a red fox in snow, morning light', status: 'rendering', tone: :active, href: '/runs/7', duration: '17:04', thumb: '/thumb/7', lightbox_url: '/runs/7/lightbox' },
      { id: 6, face: :queued, prompt: 'a lighthouse in fog', status: 'queued', tone: :neutral, href: '/runs/6', duration: '16:58', thumb: nil, lightbox_url: '/runs/6/lightbox' },
    ]
  end

  def fragment
    Nokogiri::HTML.fragment(described_class.new(entries: entries, url: '/runs/rail').call)
  end

  it 'renders one tile per entry, linking to the run' do
    tiles = fragment.css('.kit-run-tile')

    expect(tiles.count).to eq(2)
    expect(tiles.first.at('.kit-run-tile-link')['href']).to eq('/runs/7')
    expect(tiles.first.at('.kit-run-tile-prompt').text).to eq('a red fox in snow, morning light')
    expect(tiles.first.at('.kit-run-tile-duration').text).to eq('17:04')
  end

  it 'carries the copy chip with the full prompt as its cargo' do
    tile = fragment.css('.kit-run-tile').first
    chip = tile.at('.kit-run-tile-caption .kit-copy-chip')

    expect(chip['data-kit--copy-chip-text-value']).to eq('a red fox in snow, morning light')
    expect(chip['data-controller']).to eq('kit--copy-chip')
  end

  it 'marks each tile with its face' do
    tiles = fragment.css('.kit-run-tile')

    expect(tiles.first['class']).to include('kit-run-tile-running')
    expect(tiles.last['class']).to include('kit-run-tile-queued')
  end

  it 'carries the image when there is one, the status badge centered when not' do
    tiles = fragment.css('.kit-run-tile')

    expect(tiles.first.at('.kit-run-tile-media img')['src']).to eq('/thumb/7')
    expect(tiles.first.at('.kit-run-tile-media .kit-badge')).to be_nil
    expect(tiles.last.at('.kit-run-tile-media .kit-badge').text).to eq('queued')
  end

  it 'overlays the run id on the done thumbnail — queue order verifiable by eye' do
    done = { id: 5, face: :done, prompt: 'a done run', status: 'done', tone: :done, href: '/runs/5', duration: '16:50', thumb: '/thumb/5', lightbox_url: '/runs/5.lightbox' }
    html = Nokogiri::HTML.fragment(described_class.new(entries: [done], url: '/runs/rail').call)

    expect(html.at('.kit-run-tile-row-id').text).to eq('#5')
  end

  it 'clicks through to the whole page, not the enclosing frame' do
    expect(fragment.at('.kit-run-tile-link')['data-turbo-frame']).to eq('_top')
  end

  it 'carries the lightbox url the dialog controller opens on click' do
    expect(fragment.at('.kit-run-tile-link')['data-lightbox-url']).to eq('/runs/7/lightbox')
  end

  it 'is one self-refreshing frame over the rail url, inside the refreshing wrapper' do
    region = fragment.at('.kit-run-rail-region')
    frame = region.at('turbo-frame')

    expect(region['data-controller']).to eq('kit--run-rail')
    expect(region.at('.kit-run-rail-refreshing').text).to eq('refreshing…')
    expect(frame['id']).to eq('run-rail')
    expect(frame['src']).to eq('/runs/rail')
    expect(frame['data-kit--run-rail-target']).to eq('frame')
  end

  it 'renders the active slot inside the frame when the page pins one' do
    run = Comfy::Run::T2I.create!(base_prompt: 'a live run', params: Comfy::Run::T2I::ParametersCoder.default)
    run.transition_to!(:expanding)
    slot = Components::Pages::Runs::ActiveSlot.new(run: run)
    html = Nokogiri::HTML.fragment(described_class.new(entries: [], url: '/runs/rail', slot: slot).call)

    expect(html.at('.kit-active-slot')).to be_present
    expect(html.at('.kit-active-slot-caption').text).to include('expanding')
  end

  it 'renders frame-only when no slot is pinned' do
    expect(fragment.at('.kit-active-slot')).to be_nil
  end

  it 'says its empty state plainly' do
    empty = Nokogiri::HTML.fragment(described_class.new(entries: [], url: '/runs/rail').call)

    expect(empty.at('.kit-run-rail-empty').text).to eq('No runs yet')
    expect(empty.css('.kit-run-tile')).to be_empty
  end
end
