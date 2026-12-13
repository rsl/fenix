# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::Deletion do
  let(:run) do
    Comfy::Run::T2I.create!(
      base_prompt: 'a lighthouse in fog',
      params: Comfy::Run::T2I::ParametersCoder.default,
    )
  end

  describe 'discard' do
    it 'allows queued, done, and failed runs' do
      run.discard!

      expect(run.reload).to be_discarded
      expect(run.discarded_at).to be_present
    end

    it 'refuses a working run that owes the box its completion' do
      run.transition_to!('pending')

      expect do
        run.discard!
      end.to raise_error(ArgumentError, /owes the box its completion/)

      expect(run.reload).not_to be_discarded
    end

    it 'leaves children untouched behind the tombstone' do
      run.transition_to!('pending')
      run.transition_to!('rendering')
      run.transition_to!('done')
      Comfy::Output.create!(run: run, variant: 'final', node_id: '9')
      run.discard!

      expect { Comfy::Output.find_by(run_id: run.id) }.not_to raise_error
      expect(Comfy::Output.where(run_id: run.id)).to exist
    end
  end

  describe 'purge' do
    let(:other_run) do
      Comfy::Run::T2I.create!(
        base_prompt: 'a lighthouse in fog',
        params: Comfy::Run::T2I::ParametersCoder.default,
      )
    end

    it 'refuses a run that was never discarded' do
      expect do
        run.purge!
      end.to raise_error(ArgumentError, /requires a discarded run/)
    end

    it 'refuses while another run still references it' do
      run.transition_to!('pending')
      run.transition_to!('rendering')
      run.transition_to!('done')
      run.discard!
      other_run.sources.create!(ref_gid: run.to_gid.to_s, variant: 'input')

      expect do
        run.reload.purge!
      end.to raise_error(ArgumentError, /inbound refs still point at this run/)

      expect(Comfy::Run.exists?(run.id)).to be(true)
    end

    it 'hard-deletes a discarded run with no inbound refs' do
      run.transition_to!('pending')
      run.transition_to!('rendering')
      run.transition_to!('done')
      run.discard!
      Comfy::Output.create!(run: run, variant: 'final', node_id: '9')

      run.purge!
      expect(Comfy::Run.exists?(run.id)).to be(false)
      expect(Comfy::Output.where(run_id: run.id)).not_to exist
    end
  end
end
