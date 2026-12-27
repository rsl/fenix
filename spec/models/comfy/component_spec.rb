# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Component do
  it 'binds every node instance to a real Comfy::Node binding' do
    described_class.descendants.each do |component|
      component.nodes.each_value do |instance|
        expect(instance[:binding]).to be <= Comfy::Node
      end
    end
  end

  describe Comfy::Component::Loaders::Krea2Loader do
    it 'produces the loader port contract and consumes nothing' do
      expect(described_class.produced).to eq(model: :enhancer, clip: :clip, vae: :vae)
      expect(described_class.consumed).to eq([])
    end

    it 'chains the model through both loras and the enhancer patch' do
      nodes = described_class.nodes

      expect(nodes[:turbo][:fields][:model]).to have_attributes(port: :model, from_node: :unet)
      expect(nodes[:filterbypass][:fields][:model]).to have_attributes(port: :model, from_node: :turbo)
      expect(nodes[:enhancer][:fields][:model]).to have_attributes(port: :model, from_node: :filterbypass)
    end

    it 'carries the Krea 2 file names from the box workflow' do
      nodes = described_class.nodes

      expect(nodes[:unet][:fields][:unet_name]).to eq('krea 2/raw.safetensors')
      expect(nodes[:clip][:fields]).to include(
        clip_name: 'qwen3vl_4b_uncensored_bf16.safetensors',
        type: 'krea2',
      )
      expect(nodes[:vae][:fields][:vae_name]).to eq('krea2RealVae_v10.safetensors')
    end
  end

  describe Comfy::Component::Sample do
    it 'parameterizes every tunable and consumes the wiring ports' do
      nodes = described_class.nodes_for(model_sampling: 'auraflow')

      expect(described_class.consumed).to eq(%i[model clip latent])
      expect(nodes[:model_sampling][:fields][:shift]).to eq('{param:shift}')
      expect(nodes[:guider][:fields][:cfg]).to eq('{param:cfg}')
      expect(nodes[:noise][:fields][:noise_seed]).to eq('{param:seed}')
      expect(nodes[:sampler_select][:fields][:sampler_name])
        .to eq('{param:sampler_name}')
      expect(nodes[:sigmas][:fields]).to include(
        scheduler: '{param:scheduler_name}',
        steps: '{param:steps}',
      )
    end

    it 'threads the patched model through guider and sigmas' do
      nodes = described_class.nodes_for(model_sampling: 'auraflow')

      expect(nodes[:guider][:fields][:model])
        .to have_attributes(port: :model, from_node: :model_sampling)
      expect(nodes[:sigmas][:fields][:model])
        .to have_attributes(port: :model, from_node: :model_sampling)
      expect(nodes[:sample][:fields][:latent_image])
        .to have_attributes(port: :latent, from_node: nil)
    end

    it 'drops the patch entirely for a voiceless model' do
      nodes = described_class.nodes_for({})

      expect(nodes).not_to have_key(:model_sampling)
      expect(nodes[:guider][:fields][:model]).to have_attributes(port: :model, from_node: nil)
      expect(nodes[:sigmas][:fields][:model]).to have_attributes(port: :model, from_node: nil)
    end

    it 'raises on an unknown voice' do
      expect { described_class.nodes_for(model_sampling: 'bogus') }
        .to raise_error(ArgumentError, /unknown model_sampling voice/)
    end
  end

  describe Comfy::Component::Latent do
    it 'seeds the width and height knobs' do
      expect(described_class.knob_seeds.keys).to eq(%i[width height])
      expect(described_class.nodes[:empty_latent][:fields][:width]).to eq('{knob:width}')
    end
  end

  describe Comfy::Component::Decode do
    it 'consumes the latent and vae and produces images' do
      expect(described_class.consumed).to eq(%i[latent vae])
      expect(described_class.produced).to eq(images: :decode)
    end
  end

  describe Comfy::Component::Save do
    it 'holds the stable save node name phase 5 correlates on' do
      expect(described_class.nodes.keys).to eq(%i[metadata save])
      expect(described_class.consumed).to eq(%i[images])
    end

    it 'saves through Image Saver Simple with the workflow embedded' do
      fields = described_class.nodes[:save][:fields]

      expect(fields[:images]).to have_attributes(port: :images)
      expect(fields[:filename]).to eq('fenix-%sampler_name-%scheduler_name-cfg%cfg-%stepssteps')
      expect(fields[:embed_workflow]).to be(true)
    end
  end
end
