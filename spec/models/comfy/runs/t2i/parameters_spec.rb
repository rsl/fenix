# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Runs::T2I::Parameters do
  def full_attributes(overrides = {})
    {
      width: 832, height: 1216, cfg: 3.5,
      steps: 20, sampler_name: 'euler_ancestral', scheduler_name: 'radiance_shift', shift: 1.73,
      sharpen_on: true, sharpen_amount: 60.0,
      halation_on: true, halation_preset: 'Vision3 subtle', halation_strength: 0.4,
      grain_on: false, grain_weight: 0.15,
      dither_on: false, dither_strength: 0.07,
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
      expect(parameters.loras).to eq([])
    end

    it 'raises on unknown keys' do
      expect do
        described_class.from_hash(full_attributes.merge(widht: 1))
      end.to raise_error(ArgumentError, /unknown parameter keys: widht/)
    end
  end

  describe 'loras' do
    it 'coerces entries and freezes the chain' do
      parameters = described_class.from_hash(
        full_attributes.merge(loras: [{ name: 'krea 2/style/skeel-krea-adam-32-bs1-2026-07-09_16-39-58-save-4600-100-0.safetensors', strength: '0.8' }]),
      )

      expect(parameters.loras).to eq([{ name: 'krea 2/style/skeel-krea-adam-32-bs1-2026-07-09_16-39-58-save-4600-100-0.safetensors', strength: 0.8 }])
      expect(parameters.loras).to be_frozen
      expect(parameters.loras.first).to be_frozen
    end

    it 'keeps run order — the chain order is semantic' do
      parameters = described_class.from_hash(full_attributes.merge(loras: [
        { name: 'first.safetensors', strength: 0.5 },
        { name: 'second.safetensors', strength: 1.0 },
      ]))

      expect(parameters.loras.map { |entry| entry[:name] }).to eq(['first.safetensors', 'second.safetensors'])
    end

    it 'raises on a non-array, a non-hash entry, and unknown entry keys' do
      expect { described_class.from_hash(full_attributes.merge(loras: 'skeel')) }
        .to raise_error(ArgumentError, /loras must be an array/)
      expect { described_class.from_hash(full_attributes.merge(loras: ['skeel'])) }
        .to raise_error(ArgumentError, /must be a hash/)
      expect { described_class.from_hash(full_attributes.merge(loras: [{ name: 'x', strength: 1, clip_strength: 1 }])) }
        .to raise_error(ArgumentError, /unknown lora keys: clip_strength/)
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

  describe 'triggers' do
    it 'coerces and freezes the phrase list' do
      parameters = described_class.from_hash(full_attributes.merge(triggers: ['skeel style', ' ohms'])) 

      expect(parameters.triggers).to eq(['skeel style', ' ohms'])
      expect(parameters.triggers).to be_frozen
    end

    it 'raises on a non-array and on blank phrases' do
      expect { described_class.from_hash(full_attributes.merge(triggers: 'skeel')) }
        .to raise_error(ArgumentError, /triggers must be an array/)
      expect { described_class.from_hash(full_attributes.merge(triggers: ['   '])) }
        .to raise_error(ArgumentError, /cannot be blank/)
    end
  end

  describe '#to_h' do
    it 'emits the full member set' do
      parameters = described_class.new(**full_attributes)

      expect(parameters.to_h).to eq(full_attributes.merge(loras: [], triggers: []))
    end
  end

  describe 'stage flags' do
    it 'maps the kit strings and booleans, raising on junk' do
      expect(described_class.new(sharpen_on: 'true').sharpen_on).to be(true)
      expect(described_class.new(sharpen_on: 'false').sharpen_on).to be(false)
      expect(described_class.new(sharpen_on: false).sharpen_on).to be(false)
      expect { described_class.new(sharpen_on: 'maybe') }.to raise_error(ArgumentError, /not a stage flag/)
    end
  end

  describe 'comparison' do
    it 'is equal for equal values' do
      one = described_class.new(**full_attributes)
      two = described_class.new(**full_attributes)

      expect(one).to eq(two)
    end
  end

  describe 'model-aware vocabulary' do
    it 'fills the defaults from the model family voice declarations' do
      parameters = described_class.new(model: Comfy::Model.resolve('homosimile_naixl'))

      expect(parameters.steps).to eq(28)
      expect(parameters.sampler_name).to eq('dpmpp_2m')
      expect(parameters.scheduler_name).to eq('karras')
      expect(parameters.shift).to eq(1.0)
      expect(parameters.cfg).to eq(5.0)
    end

    it 'reads the voice params the family declares and rejects knobs it does not' do
      family = Comfy::Family.find_by!(name: 'Illustrious')
      trimmed = Comfy::Family.new(
        name: 'Trimmed',
        recipe: family.recipe,
        voice_knobs: family.voice_knobs.select { |declaration| %w[steps cfg].include?(declaration['key']) },
      )
      model = Comfy::Model.new(
        family: trimmed, name: 'Trimmed', slug: 'trimmed', loader_file: 'trimmed.safetensors',
      )
      parameters = described_class.new(model: model, steps: '24', cfg: '2.5')

      expect(parameters.steps).to eq(24)
      expect(parameters.cfg).to eq(2.5)
      expect(parameters.respond_to?(:shift)).to be(false)
      expect { described_class.new(model: model, shift: 1.0) }
        .to raise_error(ArgumentError, /unknown parameter keys: shift/)
    end
  end
end
