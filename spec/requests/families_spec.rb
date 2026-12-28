# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'The family catalog', type: :request do
  let(:krea) { Comfy::Family.find_by!(name: 'Krea 2') }

  it 'lists the families with their model counts and status' do
    get '/families'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Krea 2')
    expect(response.body).to include('Illustrious')
    expect(response.body).to include("/families/#{ krea.id }")
  end

  it 'shows the recipe, voice knobs, and models of a family' do
    get family_path(krea)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('model_sampling')
    expect(response.body).to include('radiance_shift')
    expect(response.body).to include('homo_fidelis_krea_2_turbo')
    expect(response.body).to include('Edit family')
  end

  it 'renders the edit form with the name and the PATCH override' do
    get edit_family_path(krea)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="name"')
    expect(response.body).to include('value="Krea 2"')
    expect(response.body).to include('name="_method" value="patch"')
  end

  it 'updates the name and redirects to the family' do
    patch family_path(krea), params: { name: 'Krea 2 Renamed' }

    expect(response).to redirect_to(family_path(krea))
    expect(krea.reload.name).to eq('Krea 2 Renamed')
  end

  it 're-renders the edit form with the error inline when the name is blank' do
    patch family_path(krea), params: { name: '' }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('kit-knob-error')
  end
end
