# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::BoxListener do
  before { allow(ActionCable.server).to receive(:broadcast) }

  after { described_class.instance_variable_set(:@last_preview_at, nil) }

  # A minimal preview frame: 4-byte event type (1), 4-byte image-type
  # code (1 = JPEG), pixels — the box's real binary anatomy.
  def preview_frame
    [1, 1].pack('NN') + 'pixels'
  end

  it 'relays a binary frame to the rendering run as a data URL' do
    run = Comfy::Run::T2I.create!(base_prompt: 'in flight', params: Comfy::Run::T2I::ParametersCoder.default)
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)

    described_class.relay(double(type: :binary, data: preview_frame))

    expect(ActionCable.server).to have_received(:broadcast).with(
      "runs:#{ run.id }",
      run_id: run.id,
      preview: "data:image/jpeg;base64,#{ Base64.strict_encode64('pixels') }",
    )
  end

  it 'drops the frame when nothing is rendering' do
    described_class.relay(double(type: :binary, data: preview_frame))

    expect(ActionCable.server).not_to have_received(:broadcast).with(anything, hash_including(:preview))
  end

  it 'throttles the relay to one frame per gap' do
    run = Comfy::Run::T2I.create!(base_prompt: 'in flight', params: Comfy::Run::T2I::ParametersCoder.default)
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)

    described_class.relay(double(type: :binary, data: preview_frame))
    described_class.relay(double(type: :binary, data: preview_frame))

    expect(ActionCable.server).to have_received(:broadcast).with("runs:#{ run.id }", hash_including(:preview)).once
  end

  it 'drops an undersized or unknown-type frame' do
    run = Comfy::Run::T2I.create!(base_prompt: 'in flight', params: Comfy::Run::T2I::ParametersCoder.default)
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)

    described_class.relay(double(type: :binary, data: 'short'))
    described_class.relay(double(type: :binary, data: [1, 3].pack('NN') + 'pixels'))

    expect(ActionCable.server).not_to have_received(:broadcast).with(anything, hash_including(:preview))
  end

  it 'still relays text execution events' do
    run = Comfy::Run::T2I.create!(base_prompt: 'in flight', params: Comfy::Run::T2I::ParametersCoder.default)
    run.transition_to!(:expanding)
    run.transition_to!(:rendering)
    event = { type: 'executed', data: { prompt_id: run.prompt_id, node: '9', output: { images: [] } } }.to_json

    described_class.relay(double(type: :text, data: event))

    expect(ActionCable.server).to have_received(:broadcast).with('runs:rail', changed: run.id)
  end
end
