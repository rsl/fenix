# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The model catalog', type: :request do
  let(:payload) do
    {
      'UNETLoader' => {
        'input' => { 'required' => { 'unet_name' => [['krea 2/raw.safetensors', 'fresh_unet.safetensors'], {}] } },
      },
      'CheckpointLoaderSimple' => {
        'input' => { 'required' => { 'ckpt_name' => [['HomoSimile-NAIXL_v7.09.safetensors', 'new_ckpt.safetensors'], {}] } },
      },
    }
  end
  let(:krea_family) { Comfy::Family.find_by!(name: 'Krea 2') }

  before { allow(Comfy::Clients).to receive(:object_info).and_return(payload) }

  it 'lists registered models and the scanned unregistered files with the register form' do
    get '/models'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('HomoSimile NAI XL')
    expect(response.body).to include('fresh_unet.safetensors')
    expect(response.body).to include('new_ckpt.safetensors')
    expect(response.body).to include("loader_file=fresh_unet.safetensors")
  end

  it 'prefills the register form from a scanned row link' do
    get '/models', params: { family_id: krea_family.id, loader_file: 'fresh_unet.safetensors' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('fresh_unet.safetensors" selected')
  end

  it 'registers a model from a scanned file and redirects to its edit page' do
    post '/models', params: {
      name: 'Fresh', slug: 'fresh_model', family_id: krea_family.id, loader_file: 'fresh_unet.safetensors',
    }

    model = Comfy::Model.find_by!(slug: 'fresh_model')
    expect(response).to redirect_to(edit_model_path(model))
    expect(model.loader_file).to eq('fresh_unet.safetensors')
  end

  it 're-renders the catalog with errors when registration bounces' do
    post '/models', params: {
      name: '', slug: '', family_id: krea_family.id, loader_file: 'fresh_unet.safetensors',
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('kit-knob-error')
    expect(Comfy::Model.where(loader_file: 'fresh_unet.safetensors').count).to eq(0)
  end

  it 'renders the edit form with the PATCH override and the retire fold' do
    get edit_model_path(Comfy::Model.default)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="slug"')
    expect(response.body).to include('name="_method" value="patch"')
    expect(response.body).to include('Retire')
  end

  it 'updates the row and redirects to the catalog' do
    model = Comfy::Model.default
    patch model_path(model), params: {
      name: 'Krea 2 Raw', slug: 'krea_2', family_id: krea_family.id,
      loader_file: model.loader_file, lora_folder_root: 'krea 2',
    }

    expect(response).to redirect_to(models_path)
    expect(model.reload.name).to eq('Krea 2 Raw')
    expect(model.lora_folder_root).to eq('krea 2')
  end

  it 're-renders the edit form with the error inline when the update bounces' do
    model = Comfy::Model.default
    patch model_path(model), params: {
      name: model.name, slug: '', family_id: krea_family.id, loader_file: model.loader_file,
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('kit-knob-error')
  end

  it 'retires a model as a tombstone and redirects to the catalog' do
    model = Comfy::Model.resolve('rustorious_il6')

    expect { post retire_model_path(model) }.not_to change(Comfy::Model, :count)
    expect(response).to redirect_to(models_path)
    expect(model.reload).to be_discarded
  end

  it 'scans by dropping the discovery cache entry and redirects to the catalog' do
    allow(Rails.cache).to receive(:delete)

    post scan_models_path

    expect(response).to redirect_to(models_path)
    expect(Rails.cache).to have_received(:delete).with(Comfy::ModelDiscovery::CACHE_KEY)
  end
end
