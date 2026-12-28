# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Runs::T2I::ParametersCoder do
  def full_attributes(overrides = {})
    {
      width: 832, height: 1216, cfg: 3.5,
      steps: 20, sampler_name: 'euler_ancestral', scheduler_name: 'radiance_shift', shift: 1.73,
    }.merge(overrides)
  end

  let(:parameters) { Comfy::Runs::T2I::Parameters.new(**full_attributes) }

  describe '.load' do
    it 'round-trips a dumped record' do
      expect(described_class.load(described_class.dump(parameters))).to eq(parameters)
    end

    it 'parses a raw JSON string from the database' do
      raw = '{"width":832,"height":1216,"cfg":3.5,"steps":20,"sampler_name":"euler_ancestral","scheduler_name":"radiance_shift","shift":1.73}'

      expect(described_class.load(raw)).to eq(parameters)
    end

    it 'accepts a hash assigned in Ruby' do
      expect(described_class.load(full_attributes.transform_keys(&:to_s))).to eq(parameters)
    end

    it 'defaults on blank' do
      expect(described_class.load(nil)).to eq(described_class.default)
      expect(described_class.load('')).to eq(described_class.default)
    end

    it 'raises on unknown keys' do
      expect do
        described_class.load(full_attributes.transform_keys(&:to_s).merge('widht' => 1))
      end.to raise_error(ArgumentError, /unknown parameter keys/)
    end

    it 'fills missing keys from the vocabulary defaults' do
      loaded = described_class.load({ 'width' => 832 })

      expect(loaded.width).to eq(832)
      expect(loaded.steps).to eq(Comfy::Model.default.family.voice_defaults.fetch(:steps))
      expect(loaded.sharpen_amount).to eq(Comfy::Components::Sharpening::DEFAULT_AMOUNT)
    end
  end

  describe '.dump' do
    it 'emits clean JSON for a Parameters record' do
      expect(described_class.dump(parameters))
        .to eq('{"width":832,"height":1216,"steps":20,"sampler_name":"euler_ancestral","scheduler_name":"radiance_shift","shift":1.73,"cfg":3.5,"loras":[],"triggers":[],"sharpen_on":true,"sharpen_amount":75.0,"halation_on":true,"halation_preset":"CineStill 800T","halation_strength":0.35,"grain_on":true,"grain_weight":0.2,"dither_on":false,"dither_strength":0.07}')
    end

    it 'raises on anything else' do
      expect do
        described_class.dump('not parameters')
      end.to raise_error(ArgumentError, /cannot dump/)
    end
  end
end
