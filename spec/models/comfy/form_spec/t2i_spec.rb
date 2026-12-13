# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::FormSpec::T2I do
  subject(:spec) { described_class }

  it 'opens with the prompt group: idea text and the expansion selects' do
    prompt = spec.groups.first

    expect(prompt).to have_attributes(key: :prompt, label: 'Idea', open: true)
    expect(prompt.knobs.map(&:key)).to eq(%i[idea expander depth])
    expect(spec.find(:idea)).to have_attributes(kind: :text, rows: 4)
    expect(spec.find(:expander)).to have_attributes(
      kind: :select,
      options: %i[natural_language tags ideogram],
      default: :natural_language,
    )
    expect(spec.find(:depth)).to have_attributes(kind: :select, options: %i[lean robust], default: :lean)
  end

  it 'sizes dimensions to the composition\'s knob seeds' do
    expect(spec.find(:width)).to have_attributes(kind: :number, bounds: 512..2048, step: 64, default: 1024)
    expect(spec.find(:height)).to have_attributes(kind: :number, bounds: 512..2048, step: 64, default: 1024)
  end

  it 'keeps the seed override optional and inside the uint64 range the run generates' do
    expect(spec.find(:seed)).to have_attributes(kind: :number, bounds: 0..(2**64 - 1), optional: true)
  end

  it 'stays frozen after definition' do
    expect(spec).to be_frozen
    expect(spec.groups).to all(be_frozen)
  end
end
