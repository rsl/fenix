# Comfy::Piece is the registry of workflow pieces: the single-node
# Comfy::Component subclasses family recipes compose. Explicit on purpose —
# deriving the constant by camelizing a key is string surgery that crashes
# at dispatch on any mismatch. The lambdas resolve lazily: the registry
# references no piece constant at load time. Keys are the stored vocabulary
# as jsonb holds them — strings, not symbols.
module Comfy
  module Piece
    # rubocop:disable-next Style/StringHashKeys -- the recipe vocabulary is string-native.
    REGISTRY = {
      'unet' => -> { Components::Loaders::UNET },
      'model_lora' => -> { Components::Loaders::LoRA },
      'krea2_text_enhancer' => -> { Components::Patches::Krea2TextEnhancer },
      'clip' => -> { Components::Loaders::CLIP },
      'vae' => -> { Components::Loaders::VAE },
      'checkpoint' => -> { Components::Loaders::Checkpoint },
      'positive_encode' => -> { Components::Samplers::PositiveEncode },
      'negative_encode' => -> { Components::Samplers::NegativeEncode },
      'cfg_guider' => -> { Components::Samplers::CFGGuider },
      'noise' => -> { Components::Samplers::Noise },
      'sampler_select' => -> { Components::Samplers::SamplerSelect },
      'basic_scheduler' => -> { Components::Samplers::BasicScheduler },
      'sampler_custom_advanced' => -> { Components::Samplers::SamplerCustomAdvanced },
      'model_sampling_aura_flow' => -> { Components::Patches::ModelSamplingAuraFlow },
    }.freeze

    def self.keys = REGISTRY.keys

    def self.resolve(key)
      REGISTRY.fetch(key.to_s) { raise NameError, "no piece #{ key.inspect }" }.call
    end
  end
end
