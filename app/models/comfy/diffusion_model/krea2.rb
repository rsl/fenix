# Krea 2: its loader component and the sampling preset — the values the
# box's real Krea 2 workflow actually executes (chimera's dump of it):
# euler_ancestral / radiance_shift, 20 steps, AuraFlow shift 0.9, cfg 1.
# Shift 0.9 is the rendered-proven value; the node's stock default is
# 1.73 and is NOT what the box's workflow carries.
module Comfy
  class DiffusionModel
    class Krea2 < Comfy::DiffusionModel
      label 'Krea 2'

      loader Comfy::Component::Loaders::Krea2Loader

      # The box's library folder for Krea 2 LoRAs — the picker's scope.
      lora_folder_root 'krea 2'

      # Self-trained Krea 2 LoRAs carry the training-run marker in the
      # file name; the derived display name strips it.
      lora_training_marker '-krea-adam'

      # The sampling voice. The model_sampling key is the voice declaration
      # itself: it puts the shift patch in the Sample stage's graph and is
      # the fact the form hides the shift knob by. Checkpoint-family models
      # declare no voice — their guider and sigmas consume the raw model.
      preset shift: 0.9,
        cfg: 1.0,
        steps: 20,
        sampler_name: 'euler_ancestral',
        scheduler_name: 'radiance_shift',
        model_sampling: 'auraflow'
    end
  end
end
