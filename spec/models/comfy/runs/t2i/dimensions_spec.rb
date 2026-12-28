# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Runs::T2I::Dimensions do
  it 'computes the exact recorded dimensions from aspect and budget' do
    expect(described_class.call('4:5', 2048)).to eq([1824, 2288])
    expect(described_class.call('16:9', 1024)).to eq([1360, 768])
    expect(described_class.call('1:1', 1024)).to eq([1024, 1024])
  end

  it 'floors both dimensions to the 16px latent quantum' do
    width, height = described_class.call('3:2', 1280)

    expect(width % 16).to be_zero
    expect(height % 16).to be_zero
  end

  it 'raises on a malformed aspect' do
    expect { described_class.call('banana', 2048) }.to raise_error(ArgumentError, /bad aspect/)
  end

  it 'raises on a non-positive resolution' do
    expect { described_class.call('4:5', 0) }.to raise_error(ArgumentError, /resolution must be positive/)
  end
end
