# The one MVP pipeline: t2i. The model's loader fills the load role; the
# loose-LoRA chain, latent → sample → decode → save are generic and
# value-parameterized by the model's preset. This composition must never
# grow a conditional on which model it serves — a model needing a
# different graph is a sibling composition, not a branch here.
module Comfy
  class Composition
    class T2I < Comfy::Composition
      load :load
      component :loras, Comfy::Component::LoraChain
      component :latent, Comfy::Component::Latent
      component :sample, Comfy::Component::Sample
      component :decode, Comfy::Component::Decode
      component :save, Comfy::Component::Save

      wire from: 'load.model',    to: 'loras.model'
      wire from: 'load.clip',     to: 'loras.clip'
      wire from: 'loras.model',   to: 'sample.model'
      wire from: 'loras.clip',    to: 'sample.clip'
      wire from: 'load.vae',      to: 'decode.vae'
      wire from: 'latent.latent', to: 'sample.latent'
      wire from: 'sample.latent', to: 'decode.latent'
      wire from: 'decode.images', to: 'save.images'

      knob_vocabulary :width, :height
    end
  end
end
