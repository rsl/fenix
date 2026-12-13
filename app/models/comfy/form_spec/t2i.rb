# The t2i form spec: the Prompt fold (idea, expansion selects), the
# LoRAs fold (the loose-LoRA chip list — a list-typed group, not knobs),
# and the Settings mega fold — chimera's merge of aspect, resolution,
# seed, and the sampler tail (steps, sampler, scheduler, shift, cfg),
# whose collapsed face carries a live summary line built from the summary
# keys. Keys are form-level names that map onto Comfy::Run::T2I at
# submit: idea → base_prompt, expander/depth → columns, aspect/resolution
# → derived width/height Parameters members, sampler/scheduler →
# sampler_name/scheduler_name, seed → the run's seed column, loras and
# triggers → the params members of the same names. Defaults derive from
# the Krea2 preset — one source of truth; the spec references the model
# until a second model exists, the designated moment to parameterize the
# spec per model.
module Comfy
  FormSpec::T2I = FormSpec.define do
    preset = Comfy::DiffusionModel::Krea2.preset_values

    group :model, label: 'Model', open: true do
      select :model, options: %w[krea_2], default: 'krea_2'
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
      number :steps, bounds: 1..150, step: 1, default: preset.fetch(:steps), half: true
      select :sampler,
        options: %w[res_multistep euler_ancestral euler er_sde dpmpp_2m dpmpp_2m_sde dpmpp_3m_sde],
        default: preset.fetch(:sampler_name), half: true
      select :scheduler,
        options: %w[radiance_shift bong_tangent beta normal karras sgm_uniform simple],
        default: preset.fetch(:scheduler_name), half: true
      number :shift, bounds: 0.0..100.0, step: 0.05, default: preset.fetch(:shift), half: true
      number :cfg, bounds: 1.0..8.0, step: 0.05, default: preset.fetch(:cfg)
    end
  end
end
