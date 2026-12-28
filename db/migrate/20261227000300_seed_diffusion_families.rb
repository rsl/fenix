# Seeds the diffusion families and the nine existing model rows: Krea 2
# (raw plus the HomoFidelis Turbo variant) and Illustrious (the seven
# checkpoint models). Data literal on purpose — the rows must not
# reference Comfy::DiffusionModel, which Unit 4 deletes.
class SeedDiffusionFamilies < ActiveRecord::Migration[8.1]
  class FamilyRow < ActiveRecord::Base
    self.table_name = 'comfy_families'
  end

  class ModelRow < ActiveRecord::Base
    self.table_name = 'comfy_models'
  end

  SAMPLER_OPTIONS = %w[res_multistep euler_ancestral euler er_sde dpmpp_2m dpmpp_2m_sde dpmpp_3m_sde].freeze
  SAMPLER_LABELS = {
    'res_multistep' => 'Res Multistep',
    'euler_ancestral' => 'Euler Ancestral',
    'euler' => 'Euler',
    'er_sde' => 'ER SDE',
    'dpmpp_2m' => 'DPM++ 2M',
    'dpmpp_2m_sde' => 'DPM++ 2M SDE',
    'dpmpp_3m_sde' => 'DPM++ 3M SDE',
  }.freeze
  SCHEDULER_OPTIONS = %w[radiance_shift bong_tangent beta normal karras sgm_uniform simple].freeze
  SCHEDULER_LABELS = {
    'radiance_shift' => 'Radiance Shift',
    'bong_tangent' => 'Bong Tangent',
    'beta' => 'Beta',
    'normal' => 'Normal',
    'karras' => 'Karras',
    'sgm_uniform' => 'SGM Uniform',
    'simple' => 'Simple',
  }.freeze

  KREA_2_RECIPE = {
    'load' => [
      { 'piece' => 'unet', 'as' => 'unet', 'values' => {} },
      {
        'piece' => 'model_lora', 'as' => 'turbo',
        'values' => {
          'lora_name' => 'krea 2/silveroxides/krea2_turbo_lora_rank_512_final_nodiff.safetensors',
          'strength_model' => 0.6,
        },
      },
      {
        'piece' => 'model_lora', 'as' => 'filterbypass',
        'values' => {
          'lora_name' => 'krea 2/silveroxides/krea2filterbypass.safetensors',
          'strength_model' => 1.75,
        },
      },
      { 'piece' => 'krea2_text_enhancer', 'as' => 'enhancer', 'values' => {} },
      {
        'piece' => 'clip', 'as' => 'clip',
        'values' => { 'clip_name' => 'qwen3vl_4b_uncensored_bf16.safetensors', 'type' => 'krea2' },
      },
      {
        'piece' => 'vae', 'as' => 'vae',
        'values' => {
          'vae_name' => 'krea2RealVae_v10.safetensors',
          'disable_offload' => true,
          'precision' => 'auto',
        },
      },
    ],
    'sample' => [
      { 'piece' => 'model_sampling_aura_flow', 'as' => 'model_sampling', 'values' => {} },
      { 'piece' => 'positive_encode', 'as' => 'positive', 'values' => {} },
      { 'piece' => 'negative_encode', 'as' => 'negative', 'values' => {} },
      { 'piece' => 'cfg_guider', 'as' => 'guider', 'values' => {} },
      { 'piece' => 'noise', 'as' => 'noise', 'values' => {} },
      { 'piece' => 'sampler_select', 'as' => 'sampler_select', 'values' => {} },
      { 'piece' => 'basic_scheduler', 'as' => 'scheduler', 'values' => {} },
      { 'piece' => 'sampler_custom_advanced', 'as' => 'sampler', 'values' => {} },
    ],
  }.freeze

  ILLUSTRIOUS_RECIPE = {
    'load' => [
      { 'piece' => 'checkpoint', 'as' => 'checkpoint', 'values' => {} },
    ],
    'sample' => [
      { 'piece' => 'positive_encode', 'as' => 'positive', 'values' => {} },
      { 'piece' => 'negative_encode', 'as' => 'negative', 'values' => {} },
      { 'piece' => 'cfg_guider', 'as' => 'guider', 'values' => {} },
      { 'piece' => 'noise', 'as' => 'noise', 'values' => {} },
      { 'piece' => 'sampler_select', 'as' => 'sampler_select', 'values' => {} },
      { 'piece' => 'basic_scheduler', 'as' => 'scheduler', 'values' => {} },
      { 'piece' => 'sampler_custom_advanced', 'as' => 'sampler', 'values' => {} },
    ],
  }.freeze

  MODELS = [
    {
      'slug' => 'krea_2', 'name' => 'Krea 2', 'family' => 'Krea 2',
      'loader_file' => 'krea 2/raw.safetensors',
      'lora_folder_root' => 'krea 2', 'lora_training_marker' => '-krea-adam',
    },
    {
      'slug' => 'homo_fidelis_krea_2_turbo', 'name' => 'HomoFidelis Krea 2 Turbo', 'family' => 'Krea 2',
      'loader_file' => 'HomoFidelis_Krea2_Turbo_BF16_v1.safetensors',
      'lora_folder_root' => 'krea 2', 'lora_training_marker' => '-krea-adam',
    },
    {
      'slug' => 'kage_illustrious_x', 'name' => 'Kage Illustrious X', 'family' => 'Illustrious',
      'loader_file' => 'KageillustriousX.safetensors',
    },
    {
      'slug' => 'homo_fidelis_anima', 'name' => 'HomoFidelis Anima', 'family' => 'Illustrious',
      'loader_file' => 'HomoFidelis Anima v1.09a.safetensors',
    },
    {
      'slug' => 'homosimile_anima', 'name' => 'HomoSimile Anima', 'family' => 'Illustrious',
      'loader_file' => 'HomoSimile Anima_v20.safetensors',
    },
    {
      'slug' => 'homosimile_ilxl', 'name' => 'HomoSimile ILXL', 'family' => 'Illustrious',
      'loader_file' => 'HomoSimile-ILXL_v1.safetensors',
    },
    {
      'slug' => 'homosimile_naixl', 'name' => 'HomoSimile NAI XL', 'family' => 'Illustrious',
      'loader_file' => 'HomoSimile-NAIXL_v7.09.safetensors',
    },
    {
      'slug' => 'arthemy_western_art', 'name' => 'Arthemy Western Art', 'family' => 'Illustrious',
      'loader_file' => 'Arthemy-Western-Art_v35.safetensors',
    },
    {
      'slug' => 'rustorious_il6', 'name' => 'RustoRious IL6', 'family' => 'Illustrious',
      'loader_file' => 'rustorious_il6.safetensors',
    },
  ].freeze

  def up
    krea_2 = create_family(
      'Krea 2',
      KREA_2_RECIPE,
      { steps: 20, sampler: 'euler_ancestral', scheduler: 'radiance_shift', shift: 0.9, cfg: 1.0 },
    )
    illustrious = create_family(
      'Illustrious',
      ILLUSTRIOUS_RECIPE,
      { steps: 28, sampler: 'dpmpp_2m', scheduler: 'karras', shift: 1.0, cfg: 5.0 },
    )
    family_ids = { 'Krea 2' => krea_2.id, 'Illustrious' => illustrious.id }
    MODELS.each do |attributes|
      ModelRow.create!(attributes.except('family').merge('family_id' => family_ids.fetch(attributes['family'])))
    end
  end

  def down
    ModelRow.where(slug: MODELS.map { |attributes| attributes['slug'] }).delete_all
    FamilyRow.where(name: %w[Krea 2 Illustrious]).delete_all
  end

  private

  def create_family(name, recipe, voice)
    FamilyRow.create!(name: name, recipe: recipe, voice_knobs: voice_knobs(voice))
  end

  def voice_knobs(values)
    [
      {
        'key' => 'steps', 'kind' => 'number', 'default' => values.fetch(:steps),
        'min' => 1, 'max' => 150, 'step' => 1, 'half' => true,
      },
      {
        'key' => 'sampler', 'kind' => 'select', 'param' => 'sampler_name',
        'options' => SAMPLER_OPTIONS, 'labels' => SAMPLER_LABELS,
        'default' => values.fetch(:sampler), 'half' => true,
      },
      {
        'key' => 'scheduler', 'kind' => 'select', 'param' => 'scheduler_name',
        'options' => SCHEDULER_OPTIONS, 'labels' => SCHEDULER_LABELS,
        'default' => values.fetch(:scheduler), 'half' => true,
      },
      {
        'key' => 'shift', 'kind' => 'number', 'default' => values.fetch(:shift),
        'min' => 0.0, 'max' => 100.0, 'step' => 0.05, 'half' => true,
      },
      {
        'key' => 'cfg', 'kind' => 'number', 'default' => values.fetch(:cfg),
        'min' => 1.0, 'max' => 8.0, 'step' => 0.05,
      },
    ]
  end
end
