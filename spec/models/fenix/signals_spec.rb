# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Fenix::Signals do
  let(:run) { instance_double(Comfy::Run, id: 7, status: 'rendering') }

  before { allow(ActionCable.server).to receive(:broadcast) }

  it 'publishes the stage on the run stream and one fact on the rail stream' do
    described_class.broadcast_stage(run)

    expect(ActionCable.server).to have_received(:broadcast).with('runs:7', stage: 'rendering')
    expect(ActionCable.server).to have_received(:broadcast).with('runs:rail', changed: 7)
  end

  it 'announces a new run on the rail stream alone' do
    described_class.broadcast_rail(run)

    expect(ActionCable.server).to have_received(:broadcast).with('runs:rail', changed: 7).once
  end

  it 'carries the preview pixels on the run stream alone' do
    described_class.broadcast_preview(run, 'data:image/jpeg;base64,AAAA')

    expect(ActionCable.server).to have_received(:broadcast).with('runs:7', run_id: 7, preview: 'data:image/jpeg;base64,AAAA').once
    expect(ActionCable.server).not_to have_received(:broadcast).with('runs:rail', anything)
  end
end
