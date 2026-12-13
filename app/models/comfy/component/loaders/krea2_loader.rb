module Comfy
  class Component
    # Zeitwerk creates this namespace as a module from the loaders/
    # directory — it holds the components that fill a composition's load
    # role and nothing else.
    module Loaders
      # Krea 2's loader: the model's private loading strategy, rebuilt from the
      # box's real Krea 2 workflow. A raw UNET (not a checkpoint), two model-only
      # loras (turbo, filterbypass), the enhancer patch, Krea 2's Qwen3VL clip,
      # and the offload-controllable VAE loader. Lora chain order mirrors the
      # workflow's stack; produces model/clip/vae and nothing else is contracted.
      class Krea2Loader < Comfy::Component
        node :unet, Comfy::Node::UNETLoader,
          unet_name: 'krea 2/raw.safetensors',
          weight_dtype: 'default'

        node :turbo, Comfy::Node::LoraLoaderModelOnly,
          model: port(:model, from: :unet),
          lora_name: 'krea 2/silveroxides/krea2_turbo_lora_rank_512_final_nodiff.safetensors',
          strength_model: 0.6

        node :filterbypass, Comfy::Node::LoraLoaderModelOnly,
          model: port(:model, from: :turbo),
          lora_name: 'krea 2/silveroxides/krea2filterbypass.safetensors',
          strength_model: 1.75

        node :enhancer, Comfy::Node::Krea2TEnhancerAdvanced,
          model: port(:model, from: :filterbypass),
          enabled: true,
          strength: 0.35,
          text_scale: 1,
          debug: false

        node :clip, Comfy::Node::CLIPLoader,
          clip_name: 'qwen3vl_4b_uncensored_bf16.safetensors',
          type: 'krea2'

        node :vae, Comfy::Node::VAEUtilsCustomVAELoader,
          vae_name: 'krea2RealVae_v10.safetensors',
          disable_offload: true,
          precision: 'auto'

        produces :model, from: :enhancer
        produces :clip, from: :clip
        produces :vae, from: :vae
      end
    end
  end
end
