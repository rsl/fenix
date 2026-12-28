module Comfy
  module Components
    module Samplers
      # The noise source: the run's seed rides as a param.
      class Noise < Comfy::Component
        node :noise, Comfy::Nodes::RandomNoise,
          noise_seed: '{param:seed}'

        produces :noise, from: :noise
      end
    end
  end
end
