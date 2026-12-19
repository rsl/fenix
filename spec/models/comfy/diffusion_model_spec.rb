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
      )
    end

    it 'keeps sibling models independent' do
      expect(Comfy::DiffusionModel.loader_component).to be_nil
      expect(Comfy::DiffusionModel.preset_values).to eq({})
    end
  end
end
