# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::FormSpecs::Model do
  let(:families) { Comfy::Family.where(discarded_at: nil).order(:id).to_a }
  let(:model) { Comfy::Model.default }
  let(:files) { ['krea 2/raw.safetensors', 'fresh_unet.safetensors'] }
  let(:spec) { described_class.build(model, families: families, files: files) }

  it 'declares identity, loader, and LoRA scope groups in order' do
    expect(spec.groups.map(&:key)).to eq(%i[identity loader lora_scope])
    expect(spec.knob_keys).to eq(%i[name slug family_id loader_file lora_folder_root lora_training_marker])
    expect(spec.find(:lora_folder_root)).to have_attributes(kind: :text, optional: true)
    expect(spec.find(:lora_training_marker)).to have_attributes(kind: :text, optional: true)
  end

  it 'offers the families as a labeled select defaulting to the model family' do
    knob = spec.find(:family_id)

    expect(knob).to have_attributes(kind: :select, options: families.map(&:id), default: model.family_id)
    expect(knob.label_for(model.family_id)).to eq('Krea 2')
  end

  it 'offers the scanned files verbatim as the loader select defaulting to the model file' do
    knob = spec.find(:loader_file)

    expect(knob).to have_attributes(
      kind: :select,
      options: ['krea 2/raw.safetensors', 'fresh_unet.safetensors'],
      default: model.loader_file,
    )
    expect(knob.label_for(model.loader_file)).to eq(model.loader_file)
  end

  it 'keeps the current loader file in the options when discovery does not list it' do
    spec_with_stale_file = described_class.build(model, families: families, files: ['fresh_unet.safetensors'])

    expect(spec_with_stale_file.find(:loader_file).options)
      .to eq(['fresh_unet.safetensors', 'krea 2/raw.safetensors'])
    expect(spec_with_stale_file.find(:loader_file).default).to eq('krea 2/raw.safetensors')
  end

  it 'falls back to a text field when discovery knows no files' do
    spec_without_files = described_class.build(Comfy::Model.new, families: families, files: [])

    expect(spec_without_files.find(:loader_file)).to have_attributes(kind: :text)
    expect(spec_without_files.find(:family_id).default).to eq(families.first.id)
  end

  it 'defaults a new record loader to the first scanned file' do
    spec_new = described_class.build(Comfy::Model.new, families: families, files: ['fresh_unet.safetensors'])

    expect(spec_new.find(:loader_file).default).to eq('fresh_unet.safetensors')
  end
end

RSpec.describe Comfy::FormSpecs::Family do
  it 'declares the single name field' do
    spec = described_class.build

    expect(spec.knob_keys).to eq(%i[name])
    expect(spec.find(:name)).to have_attributes(kind: :text)
  end
end
