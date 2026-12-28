# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Model do
  let(:krea_family) { Comfy::Family.find_by!(name: 'Krea 2') }
  let(:krea) { described_class.resolve('krea_2') }

  describe 'the catalog lookups' do
    it 'defaults to the krea_2 slug' do
      expect(described_class.default).to eq(krea)
      expect(described_class::DEFAULT_SLUG).to eq('krea_2')
    end

    it 'offers only active rows in the select options and labels' do
      retired = described_class.resolve('rustorious_il6')
      retired.discard!

      expect(described_class.select_options).not_to include('rustorious_il6')
      expect(described_class.labels).not_to have_key('rustorious_il6')
      expect(described_class.registered?('rustorious_il6')).to be(false)
    end

    it 'still resolves a retired slug and falls back to the default for unknown ones' do
      retired = described_class.resolve('rustorious_il6')
      retired.discard!

      expect(described_class.resolve('rustorious_il6')).to eq(retired)
      expect(described_class.resolve_or_default('nope')).to eq(krea)
      expect { described_class.resolve('nope') }.to raise_error(NameError, /no diffusion model "nope"/)
    end
  end

  describe 'validations' do
    it 'requires name, slug, loader_file, and a family' do
      model = described_class.new

      expect(model).not_to be_valid
      expect(model.errors.attribute_names).to include(:name, :slug, :loader_file, :family)
    end

    it 'rejects a duplicate slug' do
      duplicate = described_class.new(
        name: 'Dup', slug: 'krea_2', family: krea_family, loader_file: 'dup.safetensors',
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:slug]).to include('has already been taken')
    end

    it 'rejects piece selection naming unknown roles, entries, and tweak fields' do
      unknown_role = described_class.new(
        name: 'Bad', slug: 'bad_1', family: krea_family, loader_file: 'x.safetensors',
        piece_selection: { 'decode' => {} },
      )
      unknown_entry = described_class.new(
        name: 'Bad', slug: 'bad_2', family: krea_family, loader_file: 'x.safetensors',
        piece_selection: { 'load' => { 'ghost' => { 'enabled' => false } } },
      )
      unknown_field = described_class.new(
        name: 'Bad', slug: 'bad_3', family: krea_family, loader_file: 'x.safetensors',
        piece_selection: { 'load' => { 'turbo' => { 'bogus' => 1 } } },
      )

      [unknown_role, unknown_entry, unknown_field].each(&:valid?)
      expect(unknown_role.errors[:piece_selection].join).to include('unknown role "decode"')
      expect(unknown_entry.errors[:piece_selection].join).to include('load: no entry "ghost"')
      expect(unknown_field.errors[:piece_selection].join).to include('load.turbo: unknown tweak fields bogus')
    end

    it 'rejects voice tweaks outside the family declarations or its bounds' do
      unknown = described_class.new(
        name: 'Bad', slug: 'bad_4', family: krea_family, loader_file: 'x.safetensors',
        voice_tweaks: { 'warp' => 1 },
      )
      out_of_bounds = described_class.new(
        name: 'Bad', slug: 'bad_5', family: krea_family, loader_file: 'x.safetensors',
        voice_tweaks: { 'steps' => 500 },
      )

      [unknown, out_of_bounds].each(&:valid?)
      expect(unknown.errors[:voice_tweaks].join).to include('is not a voice knob of the family')
      expect(out_of_bounds.errors[:voice_tweaks].join).to include('must be between 1 and 150')
    end
  end

  describe 'voice precedence and piece tweaks' do
    it 'lays the model voice tweaks over the family defaults' do
      tweaked = described_class.new(
        name: 'Tweaked', slug: 'tweaked', family: krea_family, loader_file: 'x.safetensors',
        voice_tweaks: { 'steps' => 40, 'sampler' => 'euler' },
      )

      expect(tweaked.voice_params).to eq(
        steps: 40, sampler_name: 'euler', scheduler_name: 'radiance_shift', shift: 0.9, cfg: 1.0,
      )
      expect(krea.voice_params).to eq(krea_family.voice_defaults)
    end

    it 'reads piece tweaks per role keyed by entry as' do
      tweaked = described_class.new(
        name: 'Tweaked', slug: 'tweaked', family: krea_family, loader_file: 'x.safetensors',
        piece_selection: { 'load' => { 'turbo' => { 'enabled' => false, 'values' => { 'strength_model' => 0.7 } } } },
      )

      expect(tweaked.piece_tweaks(:load)).to eq(
        'turbo' => { 'enabled' => false, 'values' => { 'strength_model' => 0.7 } },
      )
      expect(tweaked.piece_tweaks(:sample)).to eq({})
    end
  end

  describe 'retirement' do
    it 'tombstones with discarded_at and keeps the row' do
      expect { krea.discard! }.not_to change(described_class, :count)
      expect(krea).to be_discarded
      expect(described_class.active).not_to include(krea)
    end
  end
end
