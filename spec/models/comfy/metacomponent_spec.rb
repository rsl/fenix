# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Metacomponent do
  describe 'a load recipe' do
    subject(:stage) do
      described_class.build(
        krea.load_entries,
        consumed: [],
        produced: { model: :model, clip: :clip, vae: :vae },
      )
    end

    let(:krea) { Comfy::Family.find_by!(name: 'Krea 2') }

    it 'names nodes by entry as and exposes the merged piece knob seeds' do
      expect(stage.nodes.keys).to eq(%i[unet turbo filterbypass enhancer clip vae])
      expect(stage.knob_seeds).to eq({})
      expect(stage.consumed).to eq([])
    end

    it 'chains the model port through the preceding producers' do
      expect(stage.nodes[:turbo][:fields][:model]).to have_attributes(port: :model, from_node: :unet)
      expect(stage.nodes[:filterbypass][:fields][:model]).to have_attributes(port: :model, from_node: :turbo)
      expect(stage.nodes[:enhancer][:fields][:model]).to have_attributes(port: :model, from_node: :filterbypass)
    end

    it 'maps role outputs to the last producer of the piece port' do
      expect(stage.produced).to eq(model: :enhancer, clip: :clip, vae: :vae)
    end

    it 'bakes supplied entry values and piece defaults as literals, keeping unsupplied placeholders' do
      expect(stage.nodes[:turbo][:fields][:lora_name])
        .to eq('krea 2/silveroxides/krea2_turbo_lora_rank_512_final_nodiff.safetensors')
      expect(stage.nodes[:turbo][:fields][:strength_model]).to eq(0.6)
      expect(stage.nodes[:enhancer][:fields][:strength]).to eq(0.35)
      expect(stage.nodes[:unet][:fields][:unet_name]).to eq('{param:unet_name}')
      expect(stage.nodes[:unet][:fields][:weight_dtype]).to eq('default')
    end

    it 'lets an entry value override the piece param default' do
      overridden = described_class.build(
        [{ piece: 'krea2_text_enhancer', as: 'enhancer', values: { strength: 0.5 } }],
        consumed: [:model],
        produced: { model: :model },
      )

      expect(overridden.nodes[:enhancer][:fields][:strength]).to eq(0.5)
      expect(overridden.nodes[:enhancer][:fields][:model]).to have_attributes(port: :model, from_node: nil)
    end
  end

  describe 'a sample recipe' do
    subject(:stage) do
      described_class.build(
        family.sample_entries,
        consumed: %i[model clip latent],
        produced: { latent: :latent },
      )
    end

    let(:family) { Comfy::Family.find_by!(name: 'Krea 2') }

    it 'wires consumed ports left open to the metacomponent itself' do
      expect(stage.nodes[:model_sampling][:fields][:model]).to have_attributes(port: :model, from_node: nil)
      expect(stage.nodes[:positive][:fields][:clip]).to have_attributes(port: :clip, from_node: nil)
      expect(stage.nodes[:sampler][:fields][:latent_image]).to have_attributes(port: :latent, from_node: nil)
    end

    it 'wires intra-role consumers to the producer binding output name, not the link alias' do
      expect(stage.nodes[:guider][:fields][:model])
        .to have_attributes(port: :model, from_node: :model_sampling)
      expect(stage.nodes[:guider][:fields][:positive])
        .to have_attributes(port: :conditioning, from_node: :positive)
      expect(stage.nodes[:guider][:fields][:negative])
        .to have_attributes(port: :conditioning, from_node: :negative)
      expect(stage.nodes[:sampler][:fields][:noise])
        .to have_attributes(port: :noise, from_node: :noise)
      expect(stage.nodes[:sampler][:fields][:sampler])
        .to have_attributes(port: :sampler, from_node: :sampler_select)
      expect(stage.nodes[:sampler][:fields][:sigmas])
        .to have_attributes(port: :sigmas, from_node: :scheduler)
    end

    it 'leaves voice placeholders unbaked and reports the latent producer' do
      expect(stage.nodes[:guider][:fields][:cfg]).to eq('{param:cfg}')
      expect(stage.nodes[:scheduler][:fields][:steps]).to eq('{param:steps}')
      expect(stage.produced).to eq(latent: :sampler)
    end
  end

  it 'raises on duplicate entry names, unknown pieces, undeclared ports, and missing producers' do
    expect do
      described_class.build(
        [{ piece: 'unet', as: 'unet' }, { piece: 'unet', as: 'unet' }],
        consumed: [], produced: { model: :model },
      )
    end.to raise_error(ArgumentError, /duplicate entry :unet/)

    expect do
      described_class.build([{ piece: 'flux_guider', as: 'guider' }], consumed: [], produced: {})
    end.to raise_error(NameError, /no piece "flux_guider"/)

    expect do
      described_class.build(
        [{ piece: 'model_lora', as: 'lora', values: { lora_name: 'x', strength_model: 1 } }],
        consumed: [], produced: { model: :lora },
      )
    end.to raise_error(ArgumentError, /consumes undeclared port :model/)

    expect do
      described_class.build([{ piece: 'unet', as: 'unet' }], consumed: [], produced: { clip: :clip })
    end.to raise_error(ArgumentError, /no piece produces :clip/)
  end
end
