# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::FormSpecs::T2I do
  subject(:spec) { described_class.build(Comfy::Model.default) }

  let(:preset) { Comfy::Model.default.family.voice_defaults }

  it 'opens with the Model fold, then the Prompt fold: idea text and the expansion selects' do
    model = spec.groups.first
    prompt = spec.groups[1]

    expect(model).to have_attributes(key: :model, label: 'Model', open: true, summary: nil)
    expect(model.knobs.map(&:key)).to eq(%i[model])
    expect(spec.find(:model)).to have_attributes(
      kind: :select,
      options: Comfy::Model.select_options,
      default: 'krea_2',
      half: false,
    )
    expect(prompt).to have_attributes(key: :prompt, label: 'Prompt', open: true, summary: nil)
    expect(prompt.knobs.map(&:key)).to eq(%i[idea expander depth])
    expect(spec.find(:idea)).to have_attributes(kind: :text, rows: 4, half: false)
    expect(spec.find(:expander)).to have_attributes(
      kind: :select,
      options: %i[none natural_language tags ideogram],
      default: :natural_language,
      half: true,
    )
    expect(spec.find(:depth)).to have_attributes(kind: :select, options: %i[lean robust], default: :lean, half: true)
  end

  it 'merges dimensions, seed, and the sampler tail into one Settings fold' do
    settings = spec.groups.detect { |group| group.key == :settings }

    expect(settings).to have_attributes(
      key: :settings,
      label: 'Settings',
      open: false,
      summary: %i[aspect resolution steps cfg],
    )
    expect(settings.knobs.map(&:key))
      .to eq(%i[aspect resolution seed steps sampler scheduler shift cfg])

    batch_queue = spec.groups.detect { |group| group.key == :batch_queue }

    expect(batch_queue).to have_attributes(key: :batch_queue, label: 'Batch', inline: true)
    expect(batch_queue.knobs.map(&:key)).to eq(%i[batch])
  end

  it 'keeps the print-finishing stages in one fold, toggle cells opening each stage' do
    post = spec.groups.last

    expect(post).to have_attributes(key: :post, label: 'Print finishing', open: false)
    expect(post.knobs.map(&:key)).to eq(%i[
      sharpen_on sharpen_amount
      halation_on halation_preset halation_strength
      grain_on grain_weight
      dither_on dither_strength
    ])
    expect(post.knobs.select { |knob| knob.kind == :toggle }.map(&:default))
      .to eq([true, true, true, false])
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

  it 'surfaces the sampler tail with the Krea2 preset as the defaults' do
    expect(spec.find(:steps)).to have_attributes(kind: :number, bounds: 1..150, step: 1, default: preset.fetch(:steps))
    expect(spec.find(:sampler)).to have_attributes(
      kind: :select,
      options: %w[res_multistep euler_ancestral euler er_sde dpmpp_2m dpmpp_2m_sde dpmpp_3m_sde],
      default: preset.fetch(:sampler_name),
    )
    expect(spec.find(:scheduler)).to have_attributes(
      kind: :select,
      options: %w[radiance_shift bong_tangent beta normal karras sgm_uniform simple],
      default: preset.fetch(:scheduler_name),
    )
    expect(spec.find(:shift)).to have_attributes(kind: :number, bounds: 0.0..100.0, step: 0.05, default: preset.fetch(:shift))
    expect(spec.find(:cfg)).to have_attributes(kind: :number, bounds: 1.0..8.0, step: 0.05, default: preset.fetch(:cfg))
  end

  it 'keeps the seed override a fixed uint64 pin, optional by construction' do
    expect(spec.find(:seed)).to have_attributes(kind: :seed, bounds: 0..(2**64 - 1), step: 1, optional: true)
  end

  it 'stays frozen after definition' do
    expect(spec).to be_frozen
    expect(spec.groups).to all(be_frozen)
  end

  describe 'a checkpoint-family model' do
    subject(:spec) { described_class.build(Comfy::Model.resolve('homosimile_naixl')) }

    it 'builds the voice knobs from the model family declarations' do
      expect(spec.find(:steps)).to have_attributes(default: 28)
      expect(spec.find(:sampler)).to have_attributes(
        options: %w[res_multistep euler_ancestral euler er_sde dpmpp_2m dpmpp_2m_sde dpmpp_3m_sde],
        default: 'dpmpp_2m',
      )
      expect(spec.find(:sampler).label_for('dpmpp_2m')).to eq('DPM++ 2M')
      expect(spec.find(:scheduler)).to have_attributes(default: 'karras')
      expect(spec.find(:shift)).to have_attributes(default: 1.0)
      expect(spec.find(:cfg)).to have_attributes(default: 5.0)
    end

    it 'keeps the same summary keys derived from the declared voice knobs' do
      settings = spec.groups.detect { |group| group.key == :settings }

      expect(settings.summary).to eq(%i[aspect resolution steps cfg])
    end
  end
end
