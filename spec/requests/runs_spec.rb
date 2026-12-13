# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Submitting a t2i run', type: :request do
  it 'lands a queued run and redirects to its show surface' do
    post '/runs/t2i', params: { idea: 'a lighthouse in fog', expander: 'natural_language', depth: 'lean', aspect: '4:5', resolution: '2048' }

    run = Comfy::Run::T2I.order(:id).last
    expect(response).to redirect_to(run_path(run))
    expect(run).to be_queued
    expect(run.base_prompt).to eq('a lighthouse in fog')
  end

  it 're-renders the home page with the error inline and the values back' do
    post '/runs/t2i', params: { idea: '   ', aspect: '16:9' }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('kit-knob-error')
    expect(response.body).to include('value="16:9" selected')
  end

  it 'ignores unknown params — the permit list is the spec vocabulary' do
    post '/runs/t2i', params: { idea: 'a lighthouse in fog', surprise: 'nope' }

    run = Comfy::Run::T2I.order(:id).last
    expect(response).to redirect_to(run_path(run))
    expect(run.base_prompt).to eq('a lighthouse in fog')
  end

  it 'pins the seed exactly when the knob carries one' do
    post '/runs/t2i', params: { idea: 'a lighthouse in fog', seed: '18446744073709551615' }

    expect(Comfy::Run::T2I.order(:id).last.seed).to eq('18446744073709551615')
  end
end

RSpec.describe 'The run surface', type: :request do
  it "renders the run's state from the record" do
    run = Comfy::Run::T2I.submit!(idea: 'a lighthouse in fog')

    get "/runs/#{ run.id }"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('a lighthouse in fog')
    expect(response.body).to include(run.seed)
    expect(response.body).to include('queued')
  end
end
