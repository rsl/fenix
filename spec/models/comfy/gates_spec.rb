# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Gates do
  let(:run) { create_run }

  describe '.claim!' do
    it 'claims the oldest queued run — straight to rendering with no expansion configured' do
      described_class.claim!(run)

      expect(run.reload.status).to eq('rendering')
    end

    it 'refuses while another run holds the box' do
      holder = create_run(base_prompt: 'the holder')
      holder.begin_expanding!

      expect { described_class.claim!(run) }.to raise_error(described_class::Held, /holds the box/)
    end

    it 'refuses while an older run is still queued — the claim is earned by position' do
      older = create_run(base_prompt: 'the elder')

      expect { described_class.claim!(run) }.to raise_error(described_class::Held, /older run/)
      expect(older.reload.status).to eq('queued')
    end

    it 'lets a run claim once the older ones are no longer queued' do
      older = create_run(base_prompt: 'the elder')
      older.begin_expanding!
      older.transition_to!(:rendering)
      older.transition_to!(:done)

      expect { described_class.claim!(run) }.not_to raise_error
      expect(run.reload.status).to eq('rendering')
    end
  end

  describe '.dispatch_next' do
    it 'enqueues a fresh job for the oldest queued run' do
      older = create_run(base_prompt: 'the elder')
      create_run(base_prompt: 'the younger')

      expect { described_class.dispatch_next }.to change(GoodJob::Job, :count).by(1)
      newest = GoodJob::Job.order(:created_at).last
      expect(newest.serialized_params['arguments'].first['_aj_globalid']).to end_with("/#{ older.id }")
    end

    it 'is a no-op with nothing queued' do
      run.begin_expanding! # a held gate is irrelevant — only queued runs matter

      expect { described_class.dispatch_next }.not_to change(GoodJob::Job, :count)
    end
  end
end
