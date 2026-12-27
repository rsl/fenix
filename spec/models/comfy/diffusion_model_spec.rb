# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::DiffusionModel do
  describe Comfy::DiffusionModel::Krea2 do
    it 'names its loader component' do
      expect(described_class.loader_component).to eq(Comfy::Component::Loaders::Krea2Loader)
    end

    it 'carries the preset the box workflow executes' do
      expect(described_class.preset_values).to eq(
        shift: 0.9,
        cfg: 1.0,
        steps: 20,
        sampler_name: 'euler_ancestral',
        scheduler_name: 'radiance_shift',
        model_sampling: 'auraflow',
      )
    end

    it 'keeps sibling models independent' do
      expect(Comfy::DiffusionModel.loader_component).to be_nil
      expect(Comfy::DiffusionModel.preset_values).to eq({})
    end
  end

  describe Comfy::DiffusionModel::HomoSimileNaixl do
    it 'takes the shared checkpoint loader through the checkpoint DSL' do
      expect(described_class.loader_component).to eq(Comfy::Component::Loaders::Checkpoint)
    end

    it 'names its checkpoint file and carries the stock voice' do
      expect(described_class.preset_values).to eq(
        { checkpoint_name: 'HomoSimile-NAIXL_v7.09.safetensors' }.merge(
          Comfy::DiffusionModel::CHECKPOINT_VOICE,
        ),
      )
    end
  end
end
