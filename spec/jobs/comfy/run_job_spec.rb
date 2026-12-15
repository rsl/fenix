# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::RunJob do
  let(:run) do
    Comfy::Run::T2I.create!(base_prompt: 'a lighthouse in fog', params: Comfy::Run::T2I::ParametersCoder.default)
  end

  # The box's history shape: one entry per prompt id, status and outputs.
  def success_entry(prompt_id)
    {
      prompt_id => {
        'status' => { 'status_str' => 'success', 'completed' => true },
        'outputs' => { '9' => { 'images' => [{ 'filename' => 'frame.png' }] } },
      },
    }
  end

  before do
    allow(Comfy::Client).to receive(:submit).and_return('pid-1')
    allow(Comfy::Client).to receive(:history).and_return(success_entry('pid-1'))
    allow(Comfy::BoxListener).to receive(:store_history_outputs)
    allow(Pipeline::Breakers).to receive_messages(check_dispatch!: nil, record_success: nil)
  end

  it 'claims, submits, awaits, and settles the walk — outputs stored from the settled entry' do
    described_class.perform_now(run)

    expect(run.reload).to be_done
    expect(Comfy::Client).to have_received(:submit)
    expect(Comfy::BoxListener).to have_received(:store_history_outputs).with(run, success_entry('pid-1')['pid-1'])
  end

  it 'fails the run when the box finished the prompt with an error status' do
    allow(Comfy::Client).to receive(:history)
      .and_return('pid-1' => { 'status' => { 'status_str' => 'error' } })

    described_class.perform_now(run)

    expect(run.reload).to be_failed
    expect(run.status_reason).to include('the box failed prompt pid-1')
  end

  it 'leaves a Held claim to the retry law — the run stays queued and a fresh attempt enqueues' do
    elder = Comfy::Run::T2I.create!(base_prompt: 'the elder', params: Comfy::Run::T2I::ParametersCoder.default)
    run = Comfy::Run::T2I.create!(base_prompt: 'the held claimant', params: Comfy::Run::T2I::ParametersCoder.default)

    expect { described_class.perform_now(run) }.to change(GoodJob::Job, :count).by(1)
    expect(run.reload).to be_queued
    expect(elder.reload).to be_queued
  end

  it 'parks the run when dispatch is paused by a tripped breaker' do
    allow(Pipeline::Breakers).to receive(:check_dispatch!).and_raise(Pipeline::Breakers::Tripped)

    described_class.perform_now(run)

    expect(run.reload).to be_pending
  end

  it 'fails the run visibly when the walk crashes' do
    allow(Comfy::Client).to receive(:submit).and_raise(StandardError, 'boom')

    described_class.perform_now(run)

    expect(run.reload).to be_failed
    expect(run.status_reason).to include('dispatch crashed')
  end

  it 'fails a stranded rendering run — claimed but never submitted' do
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)

    described_class.perform_now(run)

    expect(run.reload).to be_failed
    expect(run.status_reason).to eq(described_class::STRANDED_CLAIM)
  end

  it 'settles a rendering run from the box history — the killed-mid-poll resume' do
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)
    run.update_columns(prompt_id: 'pid-9')
    allow(Comfy::Client).to receive(:history).and_return(success_entry('pid-9'))

    described_class.perform_now(run)

    expect(run.reload).to be_done
    expect(Comfy::BoxListener).to have_received(:store_history_outputs).with(run, success_entry('pid-9')['pid-9'])
  end

  it 'resumes an expanding run without re-rolling the expansion it already got' do
    run.transition_to!(:expanding)
    run.update_columns(expanded_prompt: 'kept expansion')
    allow(LLMExpansion).to receive(:call!)

    described_class.perform_now(run)

    expect(run.reload).to be_done
    expect(LLMExpansion).not_to have_received(:call!)
    expect(run.reload.expanded_prompt).to eq('kept expansion')
  end

  it 'runs the expansion stage for a fresh expander run — the blank gate reads expanded_prompt' do
    expanding = Comfy::Run::T2I.create!(
      base_prompt: 'a lighthouse in fog',
      params: Comfy::Run::T2I::ParametersCoder.default,
      expander_class: 'natural_language',
    )
    allow(Pipeline::Breakers).to receive_messages(check_expansion!: nil, record_expansion_success: nil)
    allow(LLMExpansion).to receive(:call!)

    described_class.perform_now(expanding)

    expect(LLMExpansion).to have_received(:call!).with(expanding)
    expect(expanding.reload).to be_done
  end
end