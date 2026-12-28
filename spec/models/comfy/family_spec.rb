# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Family do
  let(:krea) { described_class.find_by!(name: 'Krea 2') }
  let(:illustrious) { described_class.find_by!(name: 'Illustrious') }

  describe 'recipe validation' do
    it 'rejects an unknown role' do
      family = described_class.new(name: 'Bad', recipe: { 'decode' => [] })

      expect(family).not_to be_valid
      expect(family.errors[:recipe]).to include('unknown roles: decode')
    end

    it 'rejects a repeated entry name within a role' do
      family = described_class.new(
        name: 'Bad',
        recipe: { 'load' => [{ 'piece' => 'unet', 'as' => 'unet' }, { 'piece' => 'unet', 'as' => 'unet' }] },
      )

      expect(family).not_to be_valid
      expect(family.errors[:recipe]).to include('load repeats as: unet')
    end

    it 'rejects a piece key the registry does not know' do
      family = described_class.new(
        name: 'Bad',
        recipe: { 'load' => [{ 'piece' => 'flux_guider', 'as' => 'guider' }] },
      )

      expect(family).not_to be_valid
      expect(family.errors[:recipe]).to include('load names unknown pieces: flux_guider')
    end

    it 'requires a name' do
      family = described_class.new(name: '')

      expect(family).not_to be_valid
      expect(family.errors[:name]).to be_present
    end
  end

  describe 'voice knob validation' do
    it 'rejects duplicate keys' do
      family = described_class.new(name: 'Bad', voice_knobs: [
        { 'key' => 'steps', 'kind' => 'number', 'default' => 20, 'min' => 1, 'max' => 10, 'step' => 1 },
        { 'key' => 'steps', 'kind' => 'number', 'default' => 20, 'min' => 1, 'max' => 10, 'step' => 1 },
      ])

      expect(family).not_to be_valid
      expect(family.errors[:voice_knobs]).to include('duplicate knob keys: steps')
    end

    it 'rejects an unknown kind and unknown declaration fields' do
      bad_kind = described_class.new(name: 'Bad', voice_knobs: [{ 'key' => 'steps', 'kind' => 'slider' }])
      bad_field = described_class.new(name: 'Bad', voice_knobs: [
        { 'key' => 'steps', 'kind' => 'number', 'default' => 20, 'bogus' => 1 },
      ])

      expect(bad_kind).not_to be_valid
      expect(bad_kind.errors[:voice_knobs].join).to include('unknown voice knob kind :slider')
      expect(bad_field).not_to be_valid
      expect(bad_field.errors[:voice_knobs].join).to include('unknown fields: bogus')
    end
  end

  describe 'recipe entries and discovery inputs' do
    it 'returns symbolized entries with empty values defaulted' do
      entry = krea.load_entries.first

      expect(entry).to eq(piece: 'unet', as: :unet, values: {})
      expect(krea.sample_entries.map { |sample| sample[:as] })
        .to eq(%i[model_sampling positive negative guider noise sampler_select scheduler sampler])
    end

    it 'names the base loader piece and its discovery input per family' do
      expect(krea.base_loader_piece).to eq(Comfy::Components::Loaders::UNET)
      expect(krea.discovery_inputs).to eq(class_type: 'UNETLoader', input: 'unet_name')
      expect(illustrious.base_loader_piece).to eq(Comfy::Components::Loaders::Checkpoint)
      expect(illustrious.discovery_inputs).to eq(class_type: 'CheckpointLoaderSimple', input: 'ckpt_name')
    end

    it 'raises when no load piece carries a file param' do
      family = described_class.new(name: 'No loader', recipe: { 'load' => [], 'sample' => [] })

      expect { family.base_loader_piece }.to raise_error(ArgumentError, /declares no load piece with a file param/)
    end
  end

  describe 'voice declarations' do
    it 'builds knob specs with the family kinds, bounds, and labels' do
      specs = krea.voice_knob_specs.index_by(&:key)

      expect(specs.keys).to eq(%i[steps sampler scheduler shift cfg])
      expect(specs[:steps]).to have_attributes(kind: :number, bounds: 1..150, step: 1, default: 20)
      expect(specs[:sampler]).to have_attributes(kind: :select, default: 'euler_ancestral')
      expect(specs[:sampler].label_for('dpmpp_2m')).to eq('DPM++ 2M')
      expect(specs[:cfg]).to have_attributes(kind: :number, bounds: 1.0..8.0, step: 0.05, default: 1.0)
    end

    it 'keys defaults and params by placeholder param name' do
      expect(krea.voice_param_map).to eq(
        steps: :steps, sampler: :sampler_name, scheduler: :scheduler_name, shift: :shift, cfg: :cfg,
      )
      expect(krea.voice_defaults).to eq(
        steps: 20, sampler_name: 'euler_ancestral', scheduler_name: 'radiance_shift', shift: 0.9, cfg: 1.0,
      )
      expect(krea.voice_params('steps' => 30, sampler: 'euler'))
        .to eq(steps: 30, sampler_name: 'euler')
    end

    it 'reports voice keys no recipe piece references' do
      expect(krea.unreferenced_voice_keys).to eq([])
      expect(illustrious.unreferenced_voice_keys).to eq([:shift])
    end
  end

  describe 'retirement' do
    it 'tombstones with discarded_at and keeps the row' do
      family = described_class.new(name: 'Tombstone', recipe: { 'load' => [], 'sample' => [] })
      family.save!

      expect { family.discard! }.not_to change(described_class, :count)
      expect(family).to be_discarded
    end
  end
end
