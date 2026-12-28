# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Piece do
  it 'registers every recipe piece key as a string key resolving to a component subclass' do
    expect(described_class.keys).to contain_exactly(
      'unet', 'model_lora', 'krea2_text_enhancer', 'clip', 'vae', 'checkpoint',
      'positive_encode', 'negative_encode', 'cfg_guider', 'noise', 'sampler_select',
      'basic_scheduler', 'sampler_custom_advanced', 'model_sampling_aura_flow',
    )
    described_class.keys.each do |key|
      expect(described_class.resolve(key)).to be < Comfy::Component
    end
  end

  it 'resolves symbols to the same piece class' do
    expect(described_class.resolve(:unet)).to eq(Comfy::Components::Loaders::UNET)
  end

  it 'raises NameError on an unknown key' do
    expect { described_class.resolve('flux_guider') }.to raise_error(NameError, /no piece "flux_guider"/)
  end

  it 'declares the file param and discovery input on the loader pieces' do
    expect(Comfy::Components::Loaders::UNET.file_param).to eq(:unet_name)
    expect(Comfy::Components::Loaders::UNET.discovery_input).to eq(:unet_name)
    expect(Comfy::Components::Loaders::Checkpoint.file_param).to eq(:checkpoint_name)
    expect(Comfy::Components::Loaders::Checkpoint.discovery_input).to eq(:ckpt_name)
    expect(Comfy::Components::Loaders::LoRA.file_param).to be_nil
  end
end
