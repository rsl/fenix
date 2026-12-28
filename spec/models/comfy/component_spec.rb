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

  describe Comfy::Components::Latent do
    it 'seeds the width and height knobs' do
      expect(described_class.knob_seeds.keys).to eq(%i[width height])
      expect(described_class.nodes[:empty_latent][:fields][:width]).to eq('{knob:width}')
    end
  end

  describe Comfy::Components::Decode do
    it 'consumes the latent and vae and produces images' do
      expect(described_class.consumed).to eq(%i[latent vae])
      expect(described_class.produced).to eq(images: :decode)
    end
  end

  describe Comfy::Components::Save do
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
