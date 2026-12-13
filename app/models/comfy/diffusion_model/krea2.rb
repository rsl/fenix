# Krea 2: its loader component and the sampling preset lifted from the
# box's real Krea 2 workflow (euler_ancestral / radiance_shift, 20 steps,
# AuraFlow shift 1.73, cfg 1).
module Comfy
  class DiffusionModel
    class Krea2 < Comfy::DiffusionModel
      loader Comfy::Component::Loaders::Krea2Loader

      preset shift: 1.73,
        cfg: 1.0,
        steps: 20,
        sampler_name: 'euler_ancestral',
        scheduler_name: 'radiance_shift'
    end
  end
end
