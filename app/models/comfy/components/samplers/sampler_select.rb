module Comfy
  module Components
    module Samplers
      # The sampler choice: the voice's sampler_name rides as a param.
      class SamplerSelect < Comfy::Component
        node :sampler_select, Comfy::Nodes::KSamplerSelect,
          sampler_name: '{param:sampler_name}'

        produces :sampler, from: :sampler_select
      end
    end
  end
end
