# The generic sampling stage: both encodes, the advanced sampler stack
# (noise → guider → sampler → sigmas → SamplerCustomAdvanced) over the
# shift-patched model. Consumes model/clip/latent from wiring; produces
# the sampled latent. Every tunable is a param — the run's diffusion model
# preset owns the values (shift, cfg, steps, sampler, scheduler).
module Comfy
  class Component
    class Sample < Comfy::Component
      node :model_sampling, Comfy::Node::ModelSamplingAuraFlow,
        model: port(:model),
        shift: '{param:shift}',
        sampling: 'flow'

      node :encode_positive, Comfy::Node::CLIPTextEncode,
        clip: port(:clip),
        text: '{param:positive_prompt}'

      node :encode_negative, Comfy::Node::CLIPTextEncode,
        clip: port(:clip),
        text: '{param:negative_prompt}'

      node :guider, Comfy::Node::CFGGuider,
        model: port(:model, from: :model_sampling),
        positive: port(:conditioning, from: :encode_positive),
        negative: port(:conditioning, from: :encode_negative),
        cfg: '{param:cfg}'

      node :noise, Comfy::Node::RandomNoise,
        noise_seed: '{param:seed}'

      node :sampler_select, Comfy::Node::KSamplerSelect,
        sampler_name: '{param:sampler_name}'

      node :sigmas, Comfy::Node::BasicScheduler,
        model: port(:model, from: :model_sampling),
        scheduler: '{param:scheduler_name}',
        steps: '{param:steps}',
        denoise: 1.0

      node :sample, Comfy::Node::SamplerCustomAdvanced,
        noise: port(:noise, from: :noise),
        guider: port(:guider, from: :guider),
        sampler: port(:sampler, from: :sampler_select),
        sigmas: port(:sigmas, from: :sigmas),
        latent_image: port(:latent)

      consumes :model, :clip, :latent
      produces :latent, from: :sample
    end
  end
end
