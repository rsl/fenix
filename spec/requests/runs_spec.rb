# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Submitting a t2i run', type: :request do
  before { allow(Comfy::LoraLibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'lands a queued run and returns to the workspace — the rail picks it up live' do
    post '/t2i/runs', params: { model: 'krea_2', idea: 'a lighthouse in fog', expander: 'natural_language', depth: 'lean', aspect: '4:5', resolution: '2048' }

    run = Comfy::Run::T2I.order(:id).last
    expect(response).to redirect_to(t2i_path)
    expect(run).to be_queued
    expect(run.model).to eq('krea_2')
    expect(run.base_prompt).to eq('a lighthouse in fog')
  end

  it 'carries the sampler tail into the params bag' do
    post '/t2i/runs', params: { model: 'krea_2', idea: 'a lighthouse in fog', steps: '32', sampler: 'dpmpp_2m', scheduler: 'karras', shift: '4.5', cfg: '2.5' }

    params = Comfy::Run::T2I.order(:id).last.params
    expect(params.steps).to eq(32)
    expect(params.sampler_name).to eq('dpmpp_2m')
    expect(params.scheduler_name).to eq('karras')
    expect(params.shift).to eq(4.5)
    expect(params.cfg).to eq(2.5)
  end

  it 're-renders the home page with the error inline and the values back' do
    post '/t2i/runs', params: { model: 'krea_2', idea: '   ', aspect: '16:9' }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('kit-knob-error')
    expect(response.body).to include('value="16:9" selected')
  end

  it 'ignores unknown params — the permit list is the spec vocabulary' do
    post '/t2i/runs', params: { model: 'krea_2', idea: 'a lighthouse in fog', surprise: 'nope' }

    run = Comfy::Run::T2I.order(:id).last
    expect(response).to redirect_to(t2i_path)
    expect(run.base_prompt).to eq('a lighthouse in fog')
  end

  it 'pins the seed exactly when the knob carries one' do
    post '/t2i/runs', params: { model: 'krea_2', idea: 'a lighthouse in fog', seed: '18446744073709551615' }

    expect(Comfy::Run::T2I.order(:id).last.seed).to eq('18446744073709551615')
  end

  it 'persists the submitted settings across a reload' do
    post '/t2i/runs', params: { model: 'krea_2', idea: 'a lighthouse in fog', sampler: 'dpmpp_2m', cfg: '2.5' }
    get '/t2i'

    expect(response.body).to include('dpmpp_2m" selected')
    expect(response.body).to include('name="cfg" id="knob_cfg" value="2.5"')
  end

  it 'keeps the settings in the session even when the submit bounces' do
    post '/t2i/runs', params: { idea: '   ', sampler: 'dpmpp_2m' }
    get '/t2i'

    expect(response.body).to include('dpmpp_2m')
  end

  it 'resets the mode to its spec defaults' do
    patch '/t2i/runs', params: { model: 'krea_2', idea: 'half-typed idea', steps: '42' }
    post '/t2i/runs/reset'

    expect(response).to redirect_to(t2i_path)

    get '/t2i'
    expect(response.body).not_to include('half-typed idea')
    expect(response.body).to include('name="steps" id="knob_steps" value="20"')
  end

  it 'persists unsubmitted edits through the draft verb' do
    patch '/t2i/runs', params: { model: 'krea_2', idea: 'half-typed idea', steps: '42' }

    expect(response).to have_http_status(:no_content)

    get '/t2i'
    expect(response.body).to include('name="steps" id="knob_steps" value="42"')
    expect(response.body).to include('half-typed idea')
  end

  it 'carries the structured lora chips and trigger phrases through the permit' do
    post '/t2i/runs', params: {
      model: 'krea_2', idea: 'a lighthouse in fog',
      loras: { 'krea 2/style/skeel.safetensors' => { active: 'true', strength: '0.8' } },
      triggers: ['ohms'],
    }

    params = Comfy::Run::T2I.order(:id).last.params
    expect(params.loras).to eq([{ name: 'krea 2/style/skeel.safetensors', strength: 0.8 }])
    expect(params.triggers).to eq(['ohms'])
  end

  it 'renders the chip cells back on a reload, checked state included' do
    post '/t2i/runs', params: {
      model: 'krea_2', idea: 'a lighthouse in fog',
      loras: { 'krea 2/style/skeel.safetensors' => { active: 'true', strength: '0.8' } },
    }
    get '/t2i'

    expect(response.body).to include('kit-lora-cell')
    expect(response.body).to include('loras[krea 2/style/skeel.safetensors][active]')
  end
end

RSpec.describe 'The run view', type: :request do
  # The address IS the lightbox view: html renders the same workspace
  # shell — the dialog opens from the address itself via lightbox
  # controller, so the server-side contract is the shell plus the run's
  # embed address reachable on the rail.
  before { allow(Comfy::LoraLibrary).to receive(:form_props).and_return(lora_options: [], lora_words: {}) }

  it 'renders the workspace shell at the run address' do
    run = Comfy::Run::T2I.submit_from_form!(model: 'krea_2', idea: 'a lighthouse in fog')

    get "/t2i/runs/#{ run.id }"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('kit-lightbox')
    expect(response.body).to include("/t2i/runs/#{ run.id }.lightbox")
  end

  it '404s an unknown run' do
    get '/t2i/runs/999999'

    expect(response).to have_http_status(:not_found)
  end
end

RSpec.describe 'The run rail reload target', type: :request do
  it 're-renders the rail frame from the records' do
    Comfy::Run::T2I.submit!(idea: 'a lighthouse in fog', params: Comfy::Run::T2I::ParametersCoder.default)

    get '/t2i/runs'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('run-rail')
  end
end

RSpec.describe 'The legacy run addresses', type: :request do
  it 'redirects the old member address to the namespaced one' do
    run = Comfy::Run::T2I.submit!(idea: 'a lighthouse in fog', params: Comfy::Run::T2I::ParametersCoder.default)

    get "/runs/#{ run.id }"

    expect(response).to redirect_to("/t2i/runs/#{ run.id }")
  end

  it 'redirects the old rail address' do
    get '/runs/rail'

    expect(response).to redirect_to('/t2i/runs')
  end
end
