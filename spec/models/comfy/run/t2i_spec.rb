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

  describe 'refs' do
    it 'exposes a GlobalID' do
      run = described_class.create!(
        base_prompt: 'a lighthouse in fog',
        params: Comfy::Run::T2I::ParametersCoder.default,
      )

      located = GlobalID::Locator.locate(run.to_gid.to_s)
      expect(located).to eq(run)
    end
  end
end
