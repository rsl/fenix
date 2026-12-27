# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Pages::Runs::Rail do
  def fragment(runs:, url: nil)
    Nokogiri::HTML.fragment(described_class.new(runs: runs, url: url).call)
  end

  it 'pins the most in-flight live run — a queued run beats nothing, a rendering one beats queued' do
    finished = create_run(base_prompt: 'finished')
    finished.transition_to!(:expanding)
    finished.transition_to!(:rendering)
    finished.transition_to!(:done)
    create_run(base_prompt: 'older live')
    promoted = create_run(base_prompt: 'promoted live')
    runs = Comfy::Run.order(id: :desc).limit(10).includes(:outputs)

    html = fragment(runs: runs)

    expect(html.at('.kit-active-slot')).to be_present
    # Two queued runs: oldest-first, the gate's own FIFO order.
    expect(html.at('.kit-active-slot-label').text).to eq('older live')

    promoted.begin_expanding!
    html = fragment(runs: runs)

    # The expanding run outranks the queued one even though it is newer —
    # only priority selects it.
    expect(html.at('.kit-active-slot-label').text).to eq('promoted live')

    promoted.transition_to!(:rendering)
    html = fragment(runs: runs)

    expect(html.at('.kit-active-slot-label').text).to eq('promoted live')
  end

  it 'renders no slot when nothing is in flight' do
    done = create_run(base_prompt: 'finished')
    done.transition_to!(:expanding)
    done.transition_to!(:rendering)
    done.transition_to!(:done)

    html = fragment(runs: [done])

    expect(html.at('.kit-active-slot')).to be_nil
    expect(html.css('.kit-run-tile').count).to eq(1)
  end

  it 'reaches a live run outside the given collection' do
    finished = create_run(base_prompt: 'finished')
    finished.transition_to!(:expanding)
    finished.transition_to!(:rendering)
    finished.transition_to!(:done)
    live = create_run(base_prompt: 'live elsewhere')

    html = fragment(runs: [finished])

    expect(html.at('.kit-active-slot').text).to include(live.base_prompt)
  end

  it 'pins the rendering run even when the window holds only queued ones' do
    rendering = create_run(base_prompt: 'the real renderer')
    rendering.transition_to!(:expanding)
    rendering.transition_to!(:rendering)
    # A batch's queued copies are all newer than the rendering run — the
    # rail window (limit 10) can hold only queued faces while the
    # renderer ages off it.
    windowed = 11.times.map do |index|
      create_run(base_prompt: "queued copy #{ index }")
    end
    runs = Comfy::Run.where(id: windowed.map(&:id)).order(id: :desc).includes(:outputs)

    html = fragment(runs: runs)

    expect(html.at('.kit-active-slot-label').text).to eq('the real renderer')
  end
end
