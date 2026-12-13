# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::T2I::ParametersCoder do
  let(:parameters) do
    Comfy::Run::T2I::Parameters.new(width: 832, height: 1216, cfg: 3.5)
  end

  describe '.load' do
    it 'round-trips a dumped record' do
      expect(described_class.load(described_class.dump(parameters))).to eq(parameters)
    end

    it 'parses a raw JSON string from the database' do
      raw = '{"width":832,"height":1216,"cfg":3.5}'

      expect(described_class.load(raw)).to eq(parameters)
    end

    it 'accepts a hash assigned in Ruby' do
      expect(described_class.load('width' => 832, 'height' => 1216, 'cfg' => 3.5)).to eq(parameters)
    end

    it 'defaults on blank' do
      expect(described_class.load(nil)).to eq(described_class.default)
      expect(described_class.load('')).to eq(described_class.default)
    end

    it 'raises on unknown keys' do
      expect do
        described_class.load('width' => 832, 'height' => 1216, 'cfg' => 3.5, 'widht' => 1)
      end.to raise_error(ArgumentError, /unknown parameter keys/)
    end

    it 'raises on missing keys' do
      expect do
        described_class.load('width' => 832)
      end.to raise_error(ArgumentError, /missing/)
    end
  end

  describe '.dump' do
    it 'emits clean JSON for a Parameters record' do
      expect(described_class.dump(parameters))
        .to eq('{"width":832,"height":1216,"cfg":3.5}')
    end

    it 'raises on anything else' do
      expect do
        described_class.dump('not parameters')
      end.to raise_error(ArgumentError, /cannot dump/)
    end
  end
end
