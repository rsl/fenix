# Persists rendered images on the box with full generation metadata —
# Image Saver Simple, not core SaveImage, so the workflow JSON and the
# sampler/step/cfg facts land in the file. The suite's metadata builder
# carries the run's real sampling values: the save node reads every
# %filename token and its embedded metadata from the wired metadata
# object, never from its own defaults (which lie — steps 20, cfg 7.0).
# The declared node names are stable — the BoxListener correlates
# outputs by node id.
module Comfy
  module Components
    class Save < Comfy::Component
      node :metadata, Comfy::Nodes::ImageSaverMetadata,
        positive: '{param:positive_prompt}',
        negative: '{param:negative_prompt}',
        width: '{knob:width}',
        height: '{knob:height}',
        seed_value: '{param:seed}',
        steps: '{param:steps}',
        cfg: '{param:cfg}',
        sampler_name: '{param:sampler_name}',
        scheduler_name: '{param:scheduler_name}'

      node :save, Comfy::Nodes::ImageSaverSimple,
        images: port(:images),
        metadata: port(:metadata, from: :metadata),
        filename: 'fenix-%sampler_name-%scheduler_name-cfg%cfg-%stepssteps',
        path: '%date',
        extension: 'png',
        lossless_webp: true,
        quality_jpeg_or_webp: 100,
        optimize_png: false,
        embed_workflow: true,
        save_workflow_as_json: false

      consumes :images
    end
  end
end
