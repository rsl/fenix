# frozen_string_literal: true

require 'rails_helper'

# The phase 1 exit test from the build plan: a run walks every lifecycle
# state; discard and purge behave per the deletion law. One file per
# phase — this pins the phase's promise; the mechanics specs underneath
# name which piece broke when it goes red.
RSpec.describe 'Phase 1 — domain core' do
  it 'walks a run through every state and refuses illegal moves' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')

    expect(run).to be_queued

    run.transition_to!('expanding')
    run.transition_to!('rendering')
    run.transition_to!('done')

    expect(run.reload).to be_done
  end

  it 'parks a queued run into pending and manual resume returns it — paused runs never dispatch' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('pending', reason: 'dispatch is paused')

    expect do
      run.transition_to!('rendering')
    end.to raise_error(ArgumentError, /cannot transition a pending run/)
    expect(run.reload).to be_pending

    run.transition_to!('queued')
    run.transition_to!('rendering')

    expect(run).to be_rendering
  end

  it 'can skip expansion on the legal path' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('rendering')

    expect(run).to be_rendering
  end

  it 'fails honestly — a reason is required and kept' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('rendering')

    expect { run.transition_to!('failed') }
      .to raise_error(ArgumentError, /requires a reason/)

    run.transition_to!('failed', reason: 'connection refused')
    expect(run.reload).to be_failed
    expect(run.status_reason).to eq('connection refused')
  end

  it 'holds a working run in place with a reason when a breaker trips' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('pending', reason: 'dispatch is paused')

    run.note!('breaker tripped on the llm endpoint')

    expect(run.reload).to be_pending
    expect(run.status_reason).to eq('breaker tripped on the llm endpoint')
  end

  it 'discards finished runs as tombstones and purges only the unref' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('rendering')
    run.transition_to!('done')

    Comfy::Output.create!(run: run, variant: 'final', node_id: '9')

    run.discard!
    expect(run.reload).to be_discarded
    expect(Comfy::Output.where(run_id: run.id)).to exist

    other = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    other.sources.create!(ref_gid: run.to_gid.to_s, variant: 'input')

    expect { run.reload.purge! }
      .to raise_error(ArgumentError, /inbound refs still point at this run/)
    expect(Comfy::Run.exists?(run.id)).to be(true)

    other.sources.delete_all
    run.reload.purge!
    expect(Comfy::Run.exists?(run.id)).to be(false)
    expect(Comfy::Output.where(run_id: run.id)).not_to exist
  end

  it 'refuses to purge a run that was never discarded' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')

    expect { run.purge! }
      .to raise_error(ArgumentError, /purge requires a discarded run/)
    expect(Comfy::Run.exists?(run.id)).to be(true)
  end

  it 'refuses to discard a run that owes the box its completion' do
    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    run.transition_to!('rendering')

    expect { run.discard! }
      .to raise_error(ArgumentError, /owes the box its completion/)
    expect(run.reload).not_to be_discarded
  end

  it 'keeps refs resolvable through the locator, honestly marked' do
    target = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    target.transition_to!('rendering')
    target.transition_to!('done')
    target.discard!

    run = Comfy::Runs::T2I.submit!(idea: 'a lighthouse in fog')
    source = run.sources.create!(ref_gid: target.to_gid.to_s, variant: 'input')

    resolved = source.resolved_ref
    expect(resolved).to eq(target)
    expect(resolved).to be_discarded
  end
end
