# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Node do
  it 'raises when a binding declares no class_type' do
    anonymous = Class.new(described_class)

    expect { anonymous.class_type }
      .to raise_error(ArgumentError, /declares no class_type/)
  end

  it "collects a binding's declared surface" do
    expect(Comfy::Nodes::KSampler.class_type).to eq('KSampler')
    expect(Comfy::Nodes::KSampler.inputs)
      .to eq(%i[model positive negative latent_image])
    expect(Comfy::Nodes::KSampler.widgets)
      .to eq(%i[seed steps cfg sampler_name scheduler denoise])
    expect(Comfy::Nodes::KSampler.outputs).to eq(%i[latent])
  end

  it 'keeps sibling bindings independent' do
    expect(Comfy::Nodes::KSampler.widgets).not_to include(:filename_prefix)
    expect(Comfy::Nodes::SaveImage.widgets).to eq(%i[filename_prefix])
    expect(Comfy::Nodes::SaveImage.inputs).to eq(%i[images])
  end

  it 'starts a fresh binding with an empty surface' do
    fresh = Class.new(described_class)

    expect(fresh.inputs).to eq([])
    expect(fresh.widgets).to eq([])
    expect(fresh.outputs).to eq([])
  end
end
