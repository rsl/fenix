# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::T2I do
  describe 'params serialization' do
    it 'persists a Parameters record and reads it back as the Data' do
      run = described_class.create!(
        base_prompt: 'a lighthouse in fog',
        params: Comfy::Run::T2I::Parameters.new(
          width: 832, height: 1216, cfg: 3.5,
          steps: 24, sampler_name: 'euler', scheduler_name: 'karras', shift: 2.5,
        ),
      )

      reloaded = described_class.find(run.id)
      expect(reloaded.params).to be_a(Comfy::Run::T2I::Parameters)
      expect(reloaded.params.to_h).to eq(
        width: 832, height: 1216, cfg: 3.5,
        steps: 24, sampler_name: 'euler', scheduler_name: 'karras', shift: 2.5,
        loras: [], triggers: [],
        sharpen_on: false, sharpen_amount: 75.0,
        halation_on: false, halation_preset: 'CineStill 800T', halation_strength: 0.35,
        grain_on: false, grain_weight: 0.2,
        dither_on: false, dither_strength: 0.07,
      )
    end

    it 'defaults params on a fresh record' do
      run = described_class.new(base_prompt: 'a lighthouse in fog')

      expect(run.params).to eq(Comfy::Run::T2I::ParametersCoder.default)
    end

    it 'refuses unknown parameter keys at the boundary' do
      expect do
        Comfy::Run::T2I::Parameters.from_hash(width: 832, height: 1216, cfg: 3.5, surprise: 1)
      end.to raise_error(ArgumentError, /unknown parameter keys/)
    end
  end

  describe 'form lora mapping' do
    let(:posted) do
      {
        'krea 2/style/skeel.safetensors' => { active: 'true', strength: '0.8' },
        'krea 2/character/off.safetensors' => { active: 'false', strength: '1.0' },
        'krea 2/style/blank strength.safetensors' => { active: 'true', strength: '' },
      }
    end

    it 'maps active entries onto the params chain in posted order' do
      run = described_class.submit_from_form!(
        model: 'krea_2', idea: 'a lighthouse in fog', expander: 'none', depth: 'lean',
        aspect: '4:5', resolution: '2048', seed: '', steps: '20', sampler: 'euler_ancestral',
        scheduler: 'radiance_shift', shift: '0.9', cfg: '1',
        loras: posted,
        triggers: [' ohms ', 'skeel style', ''],
      )

      expect(run.params.loras).to eq([
        { name: 'krea 2/style/skeel.safetensors', strength: 0.8 },
        { name: 'krea 2/style/blank strength.safetensors', strength: 1.0 },
      ])
      expect(run.params.triggers).to eq(%w[ohms skeel\ style])
    end

    it 'bounces a garbage strength as a form error, not a crash' do
      run = described_class.new(
        model: 'krea_2', base_prompt: 'a lighthouse',
        params: described_class.form_parameters(
          model: 'krea_2', idea: 'x', expander: 'none', depth: 'lean', aspect: '4:5', resolution: '2048',
          seed: '', steps: '20', sampler: 'euler_ancestral', scheduler: 'radiance_shift', shift: '0.9', cfg: '1',
        ),
      )
      described_class.validate_form_loras!(run, loras: { 'bad.safetensors' => { active: 'true', strength: 'strong' } })

      expect(run.errors[:loras]).to eq(['strength for bad.safetensors must be a number'])
    end
  end

  describe 'validation' do
    it 'requires base_prompt on submit' do
      run = described_class.new(params: Comfy::Run::T2I::ParametersCoder.default)

      expect(run.valid?).to be(true)
      expect(run.valid?(:submit)).to be(false)
      expect(run.errors[:base_prompt]).to be_present
    end
  end

  describe '.submit!' do
    it 'turns an idea into a queued run' do
      run = described_class.submit!(idea: 'a lighthouse in fog')

      expect(run).to be_persisted
      expect(run).to be_queued
      expect(run.base_prompt).to eq('a lighthouse in fog')
    end

    it 'bounces a blank idea' do
      expect do
        described_class.submit!(idea: '   ')
      end.to raise_error(ActiveRecord::RecordInvalid, /Base prompt can't be blank/)
    end

    it 'carries params and expander toggles' do
      params = Comfy::Run::T2I::Parameters.new(
        width: 832, height: 1216, cfg: 3.5,
        steps: 24, sampler_name: 'euler', scheduler_name: 'karras', shift: 2.5,
      )
      run = described_class.submit!(idea: 'a lighthouse in fog', params: params, expander_class: 'natural_language', expander_depth: 'lean')

      expect(run.params).to eq(params)
      expect(run.expander_class).to eq('natural_language')
      expect(run.expander_depth).to eq('lean')
    end
  end

  describe 'seed' do
    it 'is generated at submit, a decimal string in the ComfyUI range' do
      run = described_class.submit!(idea: 'a lighthouse in fog')

      expect(run.seed).to match(/\A\d+\z/)
      expect(run.seed.to_i).to be_between(0, 2**64 - 1)
    end

    it 'stores the exact string the record used, past the bigint edge' do
      run = described_class.submit!(idea: 'a lighthouse in fog', seed: '18446744073709551615')

      expect(run.reload.seed).to eq('18446744073709551615')
    end
  end

  describe '.submit_from_form!' do
    def expect_invalid
      yield
      raise 'expected the submit to bounce'
    rescue ActiveRecord::RecordInvalid => invalid
      invalid.record
    end

    it 'submits the form vocabulary into a queued run with derived dimensions' do
      run = described_class.submit_from_form!(
        model: 'krea_2',
        idea: 'a lighthouse in fog',
        expander: 'natural_language',
        depth: 'lean',
        aspect: '4:5',
        resolution: '2048',
      )

      expect(run).to be_persisted
      expect(run).to be_queued
      expect(run.model).to eq('krea_2')
      expect(run.base_prompt).to eq('a lighthouse in fog')
      expect(run.expander_class).to eq('natural_language')
      expect(run.expander_depth).to eq('lean')
      expect(run.params.width).to eq(Comfy::Run::T2I::Dimensions.call('4:5', 2048).first)
      expect(run.params.height).to eq(Comfy::Run::T2I::Dimensions.call('4:5', 2048).last)
      expect(run.params.steps).to eq(Comfy::DiffusionModel::Krea2.preset_values.fetch(:steps))
      expect(run.params.sampler_name).to eq(Comfy::DiffusionModel::Krea2.preset_values.fetch(:sampler_name))
      expect(run.params.scheduler_name).to eq(Comfy::DiffusionModel::Krea2.preset_values.fetch(:scheduler_name))
      expect(run.params.shift).to eq(Comfy::DiffusionModel::Krea2.preset_values.fetch(:shift))
      expect(run.params.cfg).to eq(Comfy::DiffusionModel::Krea2.preset_values.fetch(:cfg))
    end

    it 'lets the expander be disabled — none lands as no expander column' do
      run = described_class.submit_from_form!(
        model: 'krea_2',
        idea: 'a lighthouse in fog',
        expander: 'none',
        depth: 'lean',
      )

      expect(run.expander_class).to be_nil
      expect(run).not_to be_expand
    end

    it 'carries explicit sampler knobs over the preset defaults' do
      run = described_class.submit_from_form!(
        model: 'krea_2',
        idea: 'a lighthouse in fog',
        steps: '32',
        sampler: 'dpmpp_2m',
        scheduler: 'karras',
        shift: '4.5',
        cfg: '2.5',
      )

      expect(run.params.steps).to eq(32)
      expect(run.params.sampler_name).to eq('dpmpp_2m')
      expect(run.params.scheduler_name).to eq('karras')
      expect(run.params.shift).to eq(4.5)
      expect(run.params.cfg).to eq(2.5)
    end

    it 'records the chosen model as submitted, never a fallback' do
      run = described_class.submit_from_form!(idea: 'a lighthouse in fog', model: 'krea_2')

      expect(run.model).to eq('krea_2')
    end

    it 'bounces a tampered model value on its form key' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: 'a lighthouse in fog', model: 'flux')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(model: 'is not a valid choice')
    end

    it 'generates the seed when the knob is blank' do
      run = described_class.submit_from_form!(model: 'krea_2', idea: 'a lighthouse in fog')

      expect(run.seed).to match(/\A\d+\z/)
    end

    it 'pins the seed when the knob carries one' do
      run = described_class.submit_from_form!(model: 'krea_2', idea: 'a lighthouse in fog', seed: '18446744073709551615')

      expect(run.seed).to eq('18446744073709551615')
    end

    it 'bounces a submit with no model — no default exists' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: 'a lighthouse in fog')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(model: "can't be blank")
    end

    it 'bounces a blank idea with the error on the form key' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: '   ')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(idea: "can't be blank", model: "can't be blank")
    end

    it 'bounces a non-numeric pinned seed on the seed key' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: 'a lighthouse in fog', seed: 'not a number')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(model: "can't be blank", seed: 'must be a non-negative integer')
    end

    it 'bounces a tampered select value on its form key, not a crash' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: 'a lighthouse in fog', aspect: '7:11')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(aspect: 'is not a valid choice')
    end

    it 'rejects unknown keys as the programming error they are' do
      expect do
        described_class.submit_from_form!(idea: 'a lighthouse in fog', surprise: true)
      end.to raise_error(ArgumentError, /unknown form keys/)
    end
  end

  describe 'the batch queue' do
    def expect_invalid
      yield
      raise 'expected the submit to bounce'
    rescue ActiveRecord::RecordInvalid => invalid
      invalid.record
    end

    it 'queues N copies of the submitted state, returning the first' do
      runs = described_class.submit_from_form!(
        model: 'krea_2', idea: 'a lighthouse in fog', expander: 'none', depth: 'lean',
        aspect: '4:5', resolution: '2048', batch: '4',
      )

      batch = described_class.order(:id).last(4)
      expect(runs).to eq(batch.first)
      expect(batch).to all(be_queued)
      expect(batch.map(&:base_prompt)).to all(eq('a lighthouse in fog'))
    end

    it 'rolls a distinct seed per copy when the knob is blank' do
      described_class.submit_from_form!(
        model: 'krea_2', idea: 'a lighthouse in fog', expander: 'none', depth: 'lean', batch: '4',
      )

      seeds = described_class.order(:id).last(4).map(&:seed)
      expect(seeds).to all(match(/\A\d+\z/))
      expect(seeds.uniq.size).to eq(4)
    end

    it 'walks a pinned seed +1 per copy so a batch samples distinct results' do
      described_class.submit_from_form!(
        model: 'krea_2', idea: 'a lighthouse in fog', expander: 'none', depth: 'lean', batch: '4', seed: '100',
      )

      expect(described_class.order(:id).last(4).map(&:seed)).to eq(%w[100 101 102 103])
    end

    it 'bounces a tampered batch count on its form key, creating nothing' do
      invalid = expect_invalid do
        described_class.submit_from_form!(
          model: 'krea_2', idea: 'a lighthouse in fog', expander: 'none', depth: 'lean', batch: '9',
        )
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to include(batch: 'is not a valid choice')
      expect(described_class.count).to eq(0)
    end
  end
end
