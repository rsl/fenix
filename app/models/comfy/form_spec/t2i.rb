# The t2i form spec: the Prompt fold (idea, expansion selects), the
# LoRAs fold (the loose-LoRA chip list — a list-typed group, not knobs),
# and the Settings mega fold — chimera's merge of aspect, resolution,
# seed, and the sampler tail (steps, sampler, scheduler, shift, cfg),
# whose collapsed face carries a live summary line built from the summary
# keys. Keys are form-level names that map onto Comfy::Run::T2I at
# submit: idea → base_prompt, expander/depth → columns, aspect/resolution
# → derived width/height Parameters members, sampler/scheduler →
# sampler_name/scheduler_name, seed → the run's seed column, loras and
# triggers → the params members of the same names. The model select's
# options derive from the diffusion model registry — one source of truth
# for the vocabulary. The sampler tail's spec defaults derive from the
# Krea2 preset (the draft's default model); per-model defaults and the
# shift knob's visibility happen at the model-switch seam, where the
# draft's model is known.
module Comfy
  FormSpec::T2I = FormSpec.define do
    preset = Comfy::DiffusionModel::Krea2.preset_values
    sampler_tail = Comfy::Run::T2I::SAMPLER_TAIL

    group :model, label: 'Model', open: true do
      select :model,
        options: Comfy::DiffusionModel::REGISTRY.keys,
        labels: Comfy::DiffusionModel.labels,
        default: 'krea_2'
    end

    group :prompt, label: 'Prompt', open: true do
      text :idea, rows: 4
      select :expander, options: %i[none natural_language tags ideogram], default: :natural_language, half: true
      select :depth, options: %i[lean robust], default: :lean, half: true
    end

    group :loras, label: 'LoRAs' do
      list :loras
    end

    group :settings, label: 'Settings', summary: %i[aspect resolution steps cfg] do
      select :aspect, options: %w[1:1 5:4 4:5 3:2 2:3 16:9 9:16 21:9 9:21 4:3 3:4], default: '4:5', half: true
      select :resolution, options: [1024, 1280, 1536, 2048], default: 2048, half: true
      seed :seed
      number :steps, bounds: 1..150, step: 1, default: preset.fetch(sampler_tail.fetch(:steps)), half: true
      select :sampler,
        options: %w[res_multistep euler_ancestral euler er_sde dpmpp_2m dpmpp_2m_sde dpmpp_3m_sde],
        labels: {
          res_multistep: 'Res Multistep',
          euler_ancestral: 'Euler Ancestral',
          euler: 'Euler',
          er_sde: 'ER SDE',
          dpmpp_2m: 'DPM++ 2M',
          dpmpp_2m_sde: 'DPM++ 2M SDE',
          dpmpp_3m_sde: 'DPM++ 3M SDE',
        },
        default: preset.fetch(sampler_tail.fetch(:sampler)), half: true
      select :scheduler,
        options: %w[radiance_shift bong_tangent beta normal karras sgm_uniform simple],
        labels: {
          radiance_shift: 'Radiance Shift',
          bong_tangent: 'Bong Tangent',
          beta: 'Beta',
          normal: 'Normal',
          karras: 'Karras',
          sgm_uniform: 'SGM Uniform',
          simple: 'Simple',
        },
        default: preset.fetch(sampler_tail.fetch(:scheduler)), half: true
      number :shift, bounds: 0.0..100.0, step: 0.05, default: preset.fetch(sampler_tail.fetch(:shift)), half: true
      number :cfg, bounds: 1.0..8.0, step: 0.05, default: preset.fetch(sampler_tail.fetch(:cfg))
    end

    # The submit row's batch queue — chimera's count selector carried
    # over, living beside the submit button: submit queues N copies of
    # the submitted state, each rolling its own seed, walking the box FIFO.
    group :batch_queue, label: 'Batch', inline: true do
      select :batch, options: %w[1 2 4 8 16], default: '1'
    end

    # The print-finishing zone — one fold, not four: sharpening, halation,
    # grain, and dither nested into the same body (the plan's phase 9
    # shape). Each stage opens a toggle cell; the knobs that follow it
    # render inline in that cell until the next toggle. Stage defaults
    # follow chimera's chain: sharpening/halation/grain on, dither off —
    # the dither is a banding fix, applied when a print needs it. The
    # amount cap is the box's own max (150); past it the save silently
    # drops (chimera's sharpen_max note).
    # rubocop:disable Metrics/BlockLength -- the spec IS a declaration
    # block; splitting it would scatter the vocabulary.
    group :post, label: 'Print finishing' do
      toggle :sharpen_on, default: true
      number :sharpen_amount, bounds: 0.0..150.0, step: 1, default: Comfy::Component::Sharpening::DEFAULT_AMOUNT
      toggle :halation_on, default: true
      select :halation_preset, options: Comfy::Run::T2I::Parameters::PRESETS,
        default: Comfy::Component::Halation::DEFAULT_PRESET
      number :halation_strength, bounds: 0.0..1.0, step: 0.05, default: Comfy::Component::Halation::DEFAULT_STRENGTH
      toggle :grain_on, default: true
      number :grain_weight, bounds: 0.0..1.0, step: 0.05, default: Comfy::Component::Grain::DEFAULT_WEIGHT
      toggle :dither_on, default: false
      number :dither_strength, bounds: 0.0..1.0, step: 0.01, default: Comfy::Component::Dither::DEFAULT_STRENGTH
    end
    # rubocop:enable Metrics/BlockLength
  end
end
