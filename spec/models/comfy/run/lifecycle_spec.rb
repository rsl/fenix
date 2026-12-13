# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Run::Lifecycle do
  let(:run) do
    Comfy::Run::T2I.create!(
      base_prompt: 'a lighthouse in fog',
      params: Comfy::Run::T2I::ParametersCoder.default,
    )
  end

  it 'starts queued' do
    expect(run.status).to eq('queued')
    expect(run).to be_queued
  end

  it 'walks the legal path to done through expansion' do
    run.transition_to!('expanding')
    run.transition_to!('rendering')
    run.transition_to!('done')

    expect(run).to be_done
  end

  it 'claims queued straight to rendering when expansion is skipped' do
    run.transition_to!('rendering')

    expect(run).to be_rendering
  end

  it 'parks a queued run into pending and manual resume returns it' do
    run.transition_to!(:pending, reason: 'dispatch is paused')

    expect(run).to be_pending
    expect(run).to be_working

    run.transition_to!(:queued)

    expect(run.reload).to be_queued
  end

  it 'raises and holds state on an illegal jump from pending' do
    run.transition_to!(:pending, reason: 'dispatch is paused')

    expect do
      run.transition_to!('rendering')
    end.to raise_error(ArgumentError, /cannot transition a pending run/)

    expect(run.reload).to be_pending
  end

  describe 'failure' do
    it 'requires a reason' do
      run.transition_to!('rendering')

      expect do
        run.transition_to!('failed')
      end.to raise_error(ArgumentError, /requires a reason/)
    end

    it 'records the reason on the run' do
      run.transition_to!('rendering')
      run.transition_to!('failed', reason: 'connection refused')

      expect(run.reload).to be_failed
      expect(run.status_reason).to eq('connection refused')
    end

    it 'is reachable from queued — a dispatch failure fails the run honestly' do
      run.transition_to!('failed', reason: 'the box is unreachable')

      expect(run.reload).to be_failed
    end
  end

  describe 'reasons' do
    it 'can be noted on a working run' do
      run.transition_to!('rendering')
      run.note!('a node is misbehaving')

      expect(run.reload.status_reason).to eq('a node is misbehaving')
      expect(run).to be_working
    end

    it 'cannot be noted on a non-working run' do
      expect do
        run.note!('too early')
      end.to raise_error(ArgumentError, /working runs, not queued/)
    end

    it 'clear when the run progresses' do
      run.transition_to!('expanding')
      run.note!('a node is misbehaving')
      run.transition_to!('rendering')

      expect(run.reload.status_reason).to be_nil
    end
  end

  it 'ends as a terminal state' do
    run.transition_to!('failed', reason: 'connection refused')

    expect do
      run.transition_to!('pending')
    end.to raise_error(ArgumentError, /cannot transition a failed run/)
  end
end
