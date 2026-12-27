# The generic sampling stage: both encodes, the advanced sampler stack
# (noise → guider → sampler → sigmas → SamplerCustomAdvanced) over the
# model. Consumes model/clip/latent from wiring; produces the sampled
# latent. Every tunable is a param — the run's diffusion model preset
# owns the values (shift, cfg, steps, sampler, scheduler). A dynamic
# stage per the LoraChain protocol: the model-sampling shift patch rides
# the graph only when the model's preset declares a sampling voice
# (model_sampling) — the composition never branches on which model it
# serves, and a voiceless model's guider and sigmas consume the wired
# model raw.
module Comfy
  class Component
    class Sample < Comfy::Component
      consumes :model, :clip, :latent

      # The graph declaration — every node's binding and fields, loaded
      # once. The voice seam is the only runtime fill: guider and sigmas
      # declare the raw model port; nodes_for swaps the patched port in
      # when the params carry a sampling voice.
      NODES = {
        encode_positive: {
          binding: Comfy::Node::CLIPTextEncode,
          fields: { clip: port(:clip), text: '{param:positive_prompt}' },
        },
        encode_negative: {
          binding: Comfy::Node::CLIPTextEncode,
          fields: { clip: port(:clip), text: '{param:negative_prompt}' },
        },
        guider: {
          binding: Comfy::Node::CFGGuider,
          fields: {
            model: port(:model),
            positive: port(:conditioning, from: :encode_positive),
            negative: port(:conditioning, from: :encode_negative),
            cfg: '{param:cfg}',
          },
        },
        noise: {
          binding: Comfy::Node::RandomNoise,
          fields: { noise_seed: '{param:seed}' },
        },
        sampler_select: {
          binding: Comfy::Node::KSamplerSelect,
          fields: { sampler_name: '{param:sampler_name}' },
        },
        sigmas: {
          binding: Comfy::Node::BasicScheduler,
          fields: {
            model: port(:model),
            scheduler: '{param:scheduler_name}',
            steps: '{param:steps}',
            denoise: 1.0,
          },
        },
        sample: {
          binding: Comfy::Node::SamplerCustomAdvanced,
          fields: {
            noise: port(:noise, from: :noise),
            guider: port(:guider, from: :guider),
            sampler: port(:sampler, from: :sampler_select),
            sigmas: port(:sigmas, from: :sigmas),
            latent_image: port(:latent),
          },
        },
      }.freeze

      # The shift patch a voiced model's graph carries ahead of the guider.
      VOICE_PATCH = {
        binding: Comfy::Node::ModelSamplingAuraFlow,
        fields: { model: port(:model), shift: '{param:shift}', sampling: 'flow' },
      }.freeze

      def self.nodes_for(params)
        voice = params[:model_sampling]
        raise ArgumentError, "unknown model_sampling voice #{ voice.inspect }" if voice && voice != 'auraflow'

        model = voice ? port(:model, from: :model_sampling) : port(:model)
        nodes = with_model_port(model)

        return nodes unless voice

        { model_sampling: VOICE_PATCH }.merge(nodes)
      end

      # The graph with the declared model port swapped for the one the
      # params call for — the voice seam's whole runtime work.
      def self.with_model_port(model)
        NODES.transform_values do |node|
          node[:fields].key?(:model) ? node.merge(fields: node[:fields].merge(model: model)) : node
        end
      end
    end
  end
end
