# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::T2I::Parameters do
  describe '.from_hash' do
    it 'builds from a hash with string keys' do
      parameters = described_class.from_hash('width' => 832, 'height' => 1216, 'cfg' => 3.5)

      expect(parameters.width).to eq(832)
      expect(parameters.height).to eq(1216)
      expect(parameters.cfg).to eq(3.5)
    end

    it 'raises on unknown keys' do
      expect do
        described_class.from_hash(width: 832, height: 1216, cfg: 3.5, widht: 1)
      end.to raise_error(ArgumentError, /unknown parameter keys: widht/)
    end

    it 'raises on missing keys' do
      expect do
        described_class.from_hash(width: 832)
      end.to raise_error(ArgumentError, /missing/)
    end
  end

  describe '.new' do
    it 'coerces numeric strings' do
      parameters = described_class.new(width: '832', height: '1216', cfg: '3.5')

      expect(parameters.width).to eq(832)
      expect(parameters.cfg).to eq(3.5)
    end

    it 'raises on non-numeric values' do
      expect do
        described_class.new(width: 'wide', height: 1216, cfg: 3.5)
      end.to raise_error(ArgumentError)
    end

    it 'is frozen' do
      expect(described_class.new(width: 832, height: 1216, cfg: 3.5)).to be_frozen
    end
  end

  describe '#to_h' do
    it 'emits the full member set' do
      parameters = described_class.new(width: 832, height: 1216, cfg: 3.5)

      expect(parameters.to_h).to eq(width: 832, height: 1216, cfg: 3.5)
    end
  end

  describe 'comparison' do
    it 'is equal for equal values' do
      one = described_class.new(width: 832, height: 1216, cfg: 3.5)
      two = described_class.new(width: 832, height: 1216, cfg: 3.5)

      expect(one).to eq(two)
    end
  end
end
