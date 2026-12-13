# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::FormSpec::T2I do
  subject(:spec) { described_class }

  it 'opens with the prompt group: idea text and the expansion selects' do
    prompt = spec.groups.first

    expect(prompt).to have_attributes(key: :prompt, label: 'Idea', open: true)
    expect(prompt.knobs.map(&:key)).to eq(%i[idea expander depth])
    expect(spec.find(:idea)).to have_attributes(kind: :text, rows: 4, half: false)
    expect(spec.find(:expander)).to have_attributes(
      kind: :select,
      options: %i[natural_language tags ideogram],
      default: :natural_language,
      half: true,
    )
    expect(spec.find(:depth)).to have_attributes(kind: :select, options: %i[lean robust], default: :lean, half: true)
  end

  it 'offers the aspect ratios and resolution budgets instead of raw dimensions' do
    expect(spec.find(:aspect)).to have_attributes(
      kind: :select,
      options: %w[1:1 5:4 4:5 3:2 2:3 16:9 9:16 21:9 9:21 4:3 3:4],
      default: '4:5',
      half: true,
    )
    expect(spec.find(:resolution)).to have_attributes(
      kind: :select,
      options: [1024, 1280, 1536, 2048],
      default: 2048,
      half: true,
    )
  end

  it 'keeps the seed override a fixed uint64 pin, optional by construction' do
    expect(spec.find(:seed)).to have_attributes(kind: :seed, bounds: 0..(2**64 - 1), step: 1, optional: true)
  end

  it 'stays frozen after definition' do
    expect(spec).to be_frozen
    expect(spec.groups).to all(be_frozen)
  end
end
