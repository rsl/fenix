# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kit::RunRail do
  let(:entries) do
    [
      { id: 7, label: 'a red fox in snow, morning light', status: 'rendering', tone: :active, href: '/runs/7', time: '17:04', thumb: '/thumb/7', lightbox_url: '/runs/7/lightbox' },
      { id: 6, label: 'a lighthouse in fog', status: 'done', tone: :done, href: '/runs/6', time: '16:58', thumb: nil, lightbox_url: '/runs/6/lightbox' },
    ]
  end

  def fragment
    Nokogiri::HTML.fragment(described_class.new(entries: entries, url: '/runs/rail').call)
  end

  it 'renders one live row per entry, linking to the run' do
    rows = fragment.css('.kit-run-rail-row')

    expect(rows.count).to eq(2)
    expect(rows.first['href']).to eq('/runs/7')
    expect(rows.first.at('.kit-run-rail-label').text).to eq('a red fox in snow, morning light')
    expect(rows.first.at('.kit-badge')['class']).to include('kit-badge-active')
    expect(rows.last.at('.kit-badge')['class']).to include('kit-badge-done')
  end

  it 'carries a thumbnail cell per row — the image when there is one, a placeholder when not' do
    rows = fragment.css('.kit-run-rail-row')

    expect(rows.first.at('img.kit-run-rail-thumb')['src']).to eq('/thumb/7')
    expect(rows.last.at('span.kit-run-rail-thumb-empty')).to be_present
    expect(rows.last.at('img')).to be_nil
  end

  it 'clicks through to the whole page, not the enclosing frame' do
    expect(fragment.css('.kit-run-rail-row').first['data-turbo-frame']).to eq('_top')
  end

  it 'carries the lightbox url the dialog controller opens on click' do
    expect(fragment.css('.kit-run-rail-row').first['data-lightbox-url']).to eq('/runs/7/lightbox')
  end

  it 'is one self-refreshing frame over the rail url' do
    frame = fragment.at('turbo-frame')

    expect(frame['id']).to eq('run-rail')
    expect(frame['src']).to eq('/runs/rail')
    expect(frame['data-controller']).to eq('kit--run-rail')
  end

  it 'says its empty state plainly' do
    empty = Nokogiri::HTML.fragment(described_class.new(entries: [], url: '/runs/rail').call)

    expect(empty.at('.kit-run-rail-empty').text).to eq('No runs yet')
    expect(empty.css('.kit-run-rail-row')).to be_empty
  end
end
