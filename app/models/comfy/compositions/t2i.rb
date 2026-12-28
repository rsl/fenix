# The one MVP pipeline: t2i. The model's family recipe fills the load and
# sample roles; the loose-LoRA chain, latent → decode → save are generic
# and value-parameterized by the model's voice. This composition must
# never grow a conditional on which model it serves — a model needing a
# different graph is a sibling composition, not a branch here.
module Comfy
  module Compositions
    class T2I < Comfy::Composition
      role :load
      role :sample
      component :loras, Comfy::Components::LoRAChain
      component :latent, Comfy::Components::Latent
      component :decode, Comfy::Components::Decode
      component :sharpen, Comfy::Components::Sharpening
      component :halation, Comfy::Components::Halation
      component :grain, Comfy::Components::Grain
      component :dither, Comfy::Components::Dither
      component :save, Comfy::Components::Save

      wire from: 'load.model',      to: 'loras.model'
      wire from: 'load.clip',       to: 'loras.clip'
      wire from: 'loras.model',     to: 'sample.model'
      wire from: 'loras.clip',      to: 'sample.clip'
      wire from: 'load.vae',        to: 'decode.vae'
      wire from: 'latent.latent',   to: 'sample.latent'
      wire from: 'sample.latent',   to: 'decode.latent'
      # The finishing chain speaks one port name end to end — `images`,
      # decode's output, save's consumption. The linker splices an off
      # stage by looking up the wire under the produced port's name, so a
      # stage may never rename what it consumes; the box's own output
      # labels (Image Grain Add 'IMAGE', ChimeraDither 'IMAGE') live only
      # at slot 0, which is the truth that matters.
      wire from: 'decode.images',   to: 'sharpen.images'
      wire from: 'sharpen.images',  to: 'halation.images'
      wire from: 'halation.images', to: 'grain.images'
      wire from: 'grain.images',    to: 'dither.images'
      wire from: 'dither.images',   to: 'save.images'

      knob_vocabulary :width, :height
    end
  end
end
