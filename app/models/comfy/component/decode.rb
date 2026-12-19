# VAE decode of the sampled latent. Consumes the latent and the vae from
# wiring; produces the images.
module Comfy
  class Component
    class Decode < Comfy::Component
      node :decode, Comfy::Node::VAEDecode,
        samples: port(:latent),
        vae: port(:vae)

      consumes :latent, :vae
      produces :images, from: :decode
    end
  end
end
