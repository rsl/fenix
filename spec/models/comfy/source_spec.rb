# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Source do
  let(:target) do
    Comfy::Run::T2I.create!(
      base_prompt: 'a lighthouse in fog',
      params: Comfy::Run::T2I::ParametersCoder.default,
    )
  end

  let(:run) do
    Comfy::Run::T2I.create!(
      base_prompt: 'a lighthouse in fog',
      params: Comfy::Run::T2I::ParametersCoder.default,
    )
  end

  it 'resolves the stored GlobalID back to the referenced record' do
    source = run.sources.create!(ref_gid: target.to_gid.to_s, variant: 'input')

    expect(source.resolved_ref).to eq(target)
  end

  it 'resolves even when the target is discarded — callers ask discarded?' do
    source = run.sources.create!(ref_gid: target.to_gid.to_s, variant: 'input')
    target.transition_to!('pending')
    target.transition_to!('rendering')
    target.transition_to!('done')
    target.discard!

    resolved = source.resolved_ref
    expect(resolved).to eq(target)
    expect(resolved).to be_discarded
  end
end
