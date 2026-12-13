# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::T2I::Parameters do
  def full_attributes(overrides = {})
    {
      width: 832, height: 1216, cfg: 3.5,
      steps: 20, sampler_name: 'euler_ancestral', scheduler_name: 'radiance_shift', shift: 1.73,
    }.merge(overrides)
  end

  describe '.from_hash' do
    it 'builds from a hash with string keys' do
      parameters = described_class.from_hash(full_attributes.transform_keys(&:to_s))

      expect(parameters.width).to eq(832)
      expect(parameters.height).to eq(1216)
      expect(parameters.cfg).to eq(3.5)
      expect(parameters.steps).to eq(20)
      expect(parameters.sampler_name).to eq('euler_ancestral')
      expect(parameters.scheduler_name).to eq('radiance_shift')
      expect(parameters.shift).to eq(1.73)
    end

    it 'raises on unknown keys' do
      expect do
        described_class.from_hash(full_attributes.merge(widht: 1))
      end.to raise_error(ArgumentError, /unknown parameter keys: widht/)
    end
  end

  describe '.new' do
    it 'coerces numeric strings' do
      parameters = described_class.new(**full_attributes(
        width: '832', height: '1216', cfg: '3.5', steps: '20', shift: '1.73',
      ))

      expect(parameters.width).to eq(832)
      expect(parameters.cfg).to eq(3.5)
      expect(parameters.steps).to eq(20)
      expect(parameters.shift).to eq(1.73)
    end

    it 'raises on non-numeric values' do
      expect do
        described_class.new(**full_attributes(width: 'wide'))
      end.to raise_error(ArgumentError)
    end

    it 'is frozen' do
      expect(described_class.new(**full_attributes)).to be_frozen
    end
  end

  describe '#to_h' do
    it 'emits the full member set' do
      parameters = described_class.new(**full_attributes)

      expect(parameters.to_h).to eq(full_attributes)
    end
  end

  describe 'comparison' do
    it 'is equal for equal values' do
      one = described_class.new(**full_attributes)
      two = described_class.new(**full_attributes)

      expect(one).to eq(two)
    end
  end
end
