# Persists rendered images on the box with full generation metadata —
# Image Saver Simple, not core SaveImage, so the workflow JSON and the
# sampler/step/cfg facts land in the file. Its filename is a %token
# template the node resolves itself (not our {param:} grammar). The
# declared node name is stable — phase 5's BoxListener correlates outputs
# by node id.
module Comfy
  class Component
    class Save < Comfy::Component
      node :save, Comfy::Node::ImageSaverSimple,
        images: port(:images),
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
