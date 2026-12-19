# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe 'The run lightbox fragment', type: :request do
  let(:run) do
    Comfy::Run::T2I.submit!(idea: 'a lighthouse in fog', params: Comfy::Run::T2I::ParametersCoder.default)
  end

  def fragment
    Nokogiri::HTML(response.body)
  end

  before { get "/t2i/runs/#{ run.id }.lightbox" }

  it 'reads straight off the record — header row, facts, no image when none exists' do
    expect(response).to have_http_status(:ok)
    expect(fragment.at('.kit-lightbox-empty').text).to eq('No output yet')
    expect(fragment.at('.kit-lightbox-header .kit-badge').text).to eq('queued')
    expect(fragment.at('.kit-lightbox-run-id').text).to eq("##{ run.id }")
    expect(fragment.at('.kit-lightbox-created').text).to be_present
    expect(fragment.at('.kit-details').text).to include('a lighthouse in fog')
  end

  it 'carries the final output at full size when the run has one' do
    run.outputs.create!(node_id: 'save.save', variant: 'final')
      .image.attach(io: StringIO.new(png), filename: 'out.png', content_type: 'image/png')

    get "/t2i/runs/#{ run.id }.lightbox"

    expect(fragment.at('img.kit-lightbox-image')['src']).to be_present
  end

  it 'groups the facts under fenix names with a divider between groups' do
    names = fragment.css('.kit-details-group-name').map(&:text)

    expect(names).to eq(%w[Identity Sampler Mix Timing])
    expect(fragment.css('.kit-details-group').count).to eq(4)
  end

  # A 1×1 transparent PNG — enough bytes for Active Storage to call it an
  # image; the specs test our wiring, not image decoding.
  def png
    Base64.decode64(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    )
  end
end
