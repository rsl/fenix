# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::T2I do
  describe 'params serialization' do
    it 'persists a Parameters record and reads it back as the Data' do
      run = described_class.create!(
        base_prompt: 'a lighthouse in fog',
        params: Comfy::Run::T2I::Parameters.new(width: 832, height: 1216, cfg: 3.5),
      )

      reloaded = described_class.find(run.id)
      expect(reloaded.params).to be_a(Comfy::Run::T2I::Parameters)
      expect(reloaded.params.to_h).to eq(width: 832, height: 1216, cfg: 3.5)
    end

    it 'defaults params on a fresh record' do
      run = described_class.new(base_prompt: 'a lighthouse in fog')

      expect(run.params).to eq(Comfy::Run::T2I::ParametersCoder.default)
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
      params = Comfy::Run::T2I::Parameters.new(width: 832, height: 1216, cfg: 3.5)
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
        idea: 'a lighthouse in fog',
        expander: 'natural_language',
        depth: 'lean',
        aspect: '4:5',
        resolution: '2048',
      )

      expect(run).to be_persisted
      expect(run).to be_queued
      expect(run.base_prompt).to eq('a lighthouse in fog')
      expect(run.expander_class).to eq('natural_language')
      expect(run.expander_depth).to eq('lean')
      expect(run.params.width).to eq(Comfy::Run::T2I::Dimensions.call('4:5', 2048).first)
      expect(run.params.height).to eq(Comfy::Run::T2I::Dimensions.call('4:5', 2048).last)
      expect(run.params.cfg).to eq(Comfy::Run::T2I::ParametersCoder.default.cfg)
    end

    it 'generates the seed when the knob is blank' do
      run = described_class.submit_from_form!(idea: 'a lighthouse in fog')

      expect(run.seed).to match(/\A\d+\z/)
    end

    it 'pins the seed when the knob carries one' do
      run = described_class.submit_from_form!(idea: 'a lighthouse in fog', seed: '18446744073709551615')

      expect(run.seed).to eq('18446744073709551615')
    end

    it 'bounces a blank idea with the error on the form key' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: '   ')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(idea: "can't be blank")
    end

    it 'bounces a non-numeric pinned seed on the seed key' do
      invalid = expect_invalid do
        described_class.submit_from_form!(idea: 'a lighthouse in fog', seed: 'not a number')
      end

      expect(Comfy::Run::T2I.form_error_messages(invalid)).to eq(seed: 'must be a non-negative integer')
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
end
