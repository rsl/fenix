# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Linker do
  subject(:graph) do
    described_class.call(
      Comfy::Composition::T2I,
      model: Comfy::DiffusionModel::Krea2,
      knobs: knobs,
      params: params,
    )
  end

  let(:knobs) { { width: 1024, height: 1024 } }
  let(:params) do
    {
      positive_prompt: 'a lighthouse at dusk',
      negative_prompt: 'blurry',
      seed: 42,
    }
  end

  it 'keys nodes by stable stage.node ids' do
    expect(graph.keys).to eq(%w[
      load.unet load.turbo load.filterbypass load.enhancer load.clip load.vae
      latent.empty_latent
      sample.model_sampling sample.encode_positive sample.encode_negative
      sample.guider sample.noise sample.sampler_select sample.sigmas sample.sample
      decode.decode
      save.metadata save.save
    ])
  end

  # A link is [node_id, output_slot]; the slot must be a real integer —
  # a nil here is a port named after an input instead of an output, and
  # the box rejects it at validation time, not at link time.
  it 'resolves every link to a real output slot, never a nil' do
    links = graph.values.flat_map { |entry| entry[:inputs].values }
      .select { |value| value.is_a?(Array) && value.size == 2 }

    expect(links).not_to be_empty
    expect(links.map(&:last)).to all(be_a(Integer))
  end

  it 'emits ComfyUI API-format entries' do
    expect(graph['load.unet']).to eq(
      class_type: 'UNETLoader',
      inputs: { unet_name: 'krea 2/raw.safetensors', weight_dtype: 'default' },
    )
  end

  it 'resolves consumed ports to wired node ids and output slots' do
    expect(graph['sample.model_sampling'][:inputs][:model]).to eq(['load.enhancer', 0])
    expect(graph['sample.encode_positive'][:inputs][:clip]).to eq(['load.clip', 0])
    expect(graph['decode.decode'][:inputs][:vae]).to eq(['load.vae', 0])
    expect(graph['save.save'][:inputs][:images]).to eq(['decode.decode', 0])
  end

  it 'resolves intra-component references inside the stage' do
    expect(graph['sample.guider'][:inputs][:model]).to eq(['sample.model_sampling', 0])
    expect(graph['sample.sample'][:inputs][:noise]).to eq(['sample.noise', 0])
    expect(graph['sample.sample'][:inputs][:latent_image]).to eq(['latent.empty_latent', 0])
  end

  it 'fills knobs and params, preset underneath the run' do
    expect(graph['latent.empty_latent'][:inputs]).to include(width: 1024, height: 1024)
    expect(graph['sample.encode_positive'][:inputs][:text]).to eq('a lighthouse at dusk')
    expect(graph['sample.guider'][:inputs][:cfg]).to eq(1.0)
    expect(graph['sample.model_sampling'][:inputs][:shift]).to eq(0.9)
  end

  it 'lets the run override preset values' do
    overridden = described_class.call(
      Comfy::Composition::T2I,
      model: Comfy::DiffusionModel::Krea2,
      knobs: knobs,
      params: params.merge(steps: 30),
    )

    expect(overridden['sample.sigmas'][:inputs][:steps]).to eq(30)
  end

  it 'raises on a missing knob or param and on unwired consumption' do
    expect do
      described_class.call(Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: { width: 1024 }, params: params)
    end.to raise_error(ArgumentError, /unknown knob :height/)

    expect do
      described_class.call(Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs, params: params.except(:seed))
    end.to raise_error(ArgumentError, /unknown param :seed/)
  end

  describe 'a checkpoint-family model' do
    subject(:checkpoint_graph) do
      described_class.call(
        Comfy::Composition::T2I,
        model: Comfy::DiffusionModel::HomoSimileNaixl,
        knobs: knobs,
        params: params,
      )
    end

    it 'loads the raw checkpoint and samples without the shift patch' do
      expect(checkpoint_graph.keys).not_to include('sample.model_sampling')
      expect(checkpoint_graph['load.checkpoint']).to eq(
        class_type: 'CheckpointLoaderSimple',
        inputs: { ckpt_name: 'HomoSimile-NAIXL_v7.09.safetensors' },
      )
    end

    it 'feeds guider and sigmas the wired model — the load stage through the empty lora pass-through' do
      expect(checkpoint_graph['sample.guider'][:inputs][:model]).to eq(['load.checkpoint', 0])
      expect(checkpoint_graph['sample.sigmas'][:inputs][:model]).to eq(['load.checkpoint', 0])
      expect(checkpoint_graph['sample.encode_positive'][:inputs][:clip]).to eq(['load.checkpoint', 1])
    end
  end

  describe 'the loose-LoRA chain' do    let(:loras) do
      [
        { name: 'krea 2/style/first.safetensors', strength: 0.8 },
        { name: 'krea 2/character/second.safetensors', strength: 1.0 },
      ]
    end

    it 'contributes nothing to the graph when the run carries no loras' do
      expect(graph.keys.grep(/\Aloras\./)).to be_empty
    end

    it 'chains one LoraLoader per lora in run order, fed from the load stage' do
      chained = described_class.call(Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs, params: params.merge(loras: loras))

      expect(chained.keys).to include('loras.lora_0', 'loras.lora_1')
      expect(chained['loras.lora_0'][:inputs]).to include(
        model: ['load.enhancer', 0],
        clip: ['load.clip', 0],
        lora_name: 'krea 2/style/first.safetensors',
        strength_model: 0.8,
        strength_clip: 0.8,
      )
      expect(chained['loras.lora_1'][:inputs]).to include(
        model: ['loras.lora_0', 0],
        clip: ['loras.lora_0', 1],
        lora_name: 'krea 2/character/second.safetensors',
        strength_model: 1.0,
        strength_clip: 1.0,
      )
      expect(chained['sample.model_sampling'][:inputs][:model]).to eq(['loras.lora_1', 0])
      expect(chained['sample.encode_positive'][:inputs][:clip]).to eq(['loras.lora_1', 1])
    end
  end

  # The print-finishing chain: four toggle stages between decode and save.
  # All off, the graph is the pre-phase-9 shape — decode straight into
  # save — because each empty stage passes its consumed port through.
  describe 'the print-finishing chain' do
    let(:all_on) do
      {
        sharpen_on: true, sharpen_amount: 60.0,
        halation_on: true, halation_preset: 'CineStill 800T', halation_strength: 0.35,
        grain_on: true, grain_weight: 0.2,
        dither_on: true, dither_strength: 0.07,
      }
    end

    it 'contributes nothing when every stage is off — decode feeds save directly' do
      expect(graph.keys.grep(/\A(sharpen|halation|grain|dither)\./)).to be_empty
      expect(graph['save.save'][:inputs][:images]).to eq(['decode.decode', 0])
    end

    it 'chains all four stages when every toggle is on, ending in the save' do
      finished = described_class.call(Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs, params: params.merge(all_on))

      expect(finished.keys).to include(
        'sharpen.sharpening', 'halation.halation', 'grain.grain', 'dither.dither',
      )
      expect(finished['sharpen.sharpening'][:inputs]).to include(
        image: ['decode.decode', 0], amount: 60.0,
      )
      expect(finished['halation.halation'][:inputs]).to include(
        image: ['sharpen.sharpening', 0], preset: 'CineStill 800T', strength: 0.35,
      )
      expect(finished['grain.grain'][:inputs]).to include(
        image: ['halation.halation', 0], weight: 0.2,
      )
      expect(finished['dither.dither'][:inputs]).to include(
        image: ['grain.grain', 0], strength: 0.07,
      )
      expect(finished['save.save'][:inputs][:images]).to eq(['dither.dither', 0])
    end
    it 'splices an off stage out of the middle of the chain' do
      spliced = described_class.call(
        Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs,
        params: params.merge(all_on.except(:halation_on)),
      )

      expect(spliced.keys).not_to include('halation.halation')
      expect(spliced['grain.grain'][:inputs][:image]).to eq(['sharpen.sharpening', 0])
      expect(spliced['save.save'][:inputs][:images]).to eq(['dither.dither', 0])
    end

    it 'splices the head off — halation consumes the decode directly' do
      headless = described_class.call(
        Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs,
        params: params.merge(all_on.except(:sharpen_on)),
      )

      expect(headless.keys).not_to include('sharpen.sharpening')
      expect(headless['halation.halation'][:inputs][:image]).to eq(['decode.decode', 0])
    end

    it 'splices the tail off — save consumes the last live stage' do
      tailless = described_class.call(
        Comfy::Composition::T2I, model: Comfy::DiffusionModel::Krea2, knobs: knobs,
        params: params.merge(all_on.except(:dither_on)),
      )

      expect(tailless.keys).not_to include('dither.dither')
      expect(tailless['save.save'][:inputs][:images]).to eq(['grain.grain', 0])
    end
  end
end
