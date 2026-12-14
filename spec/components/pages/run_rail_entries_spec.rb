# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Components::Pages::RunRailEntries do
  let(:run) do
    Comfy::Run::T2I.create!(base_prompt: 'a lighthouse in fog', params: Comfy::Run::T2I::ParametersCoder.default)
  end

  def entry_for(status)
    run.transition_to!(:expanding) if run.status == 'queued' && status != 'queued'
    run.transition_to!(:rendering) if %w[rendering done].include?(status)
    run.transition_to!(:done) if status == 'done'
    run.transition_to!(:failed, reason: 'box exploded') if status == 'failed'
    described_class.for([run.reload]).first
  end

  it 'maps the waiting statuses to the queued face' do
    expect(entry_for('queued')[:face]).to eq(:queued)
  end

  it 'maps the in-flight statuses to the running face' do
    expect(entry_for('expanding')[:face]).to eq(:running)
    expect(entry_for('rendering')[:face]).to eq(:running)
  end

  it 'maps failed to the failed face' do
    expect(entry_for('failed')[:face]).to eq(:failed)
  end

  it 'maps done to the done face' do
    expect(entry_for('done')[:face]).to eq(:done)
  end

  it 'addresses the namespaced run and lightbox shapes' do
    entry = entry_for('queued')

    expect(entry[:href]).to eq("/t2i/runs/#{ run.id }")
    expect(entry[:lightbox_url]).to eq("/t2i/runs/#{ run.id }.lightbox")
  end

  it 'carries no thumbnail until an output image is attached' do
    expect(entry_for('queued')[:thumb]).to be_nil
  end
end
