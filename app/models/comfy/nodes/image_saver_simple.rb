module Comfy
  module Nodes
    # The Image Saver suite's save node — chosen over core SaveImage
    # because it embeds generation metadata correctly (workflow JSON in
    # the PNG, sampler/step/cfg filename tokens, hashes out).
    class ImageSaverSimple < Comfy::Node
      class_type 'Image Saver Simple'

      input :images, :metadata
      widget :filename, :path, :extension, :lossless_webp, :quality_jpeg_or_webp,
        :optimize_png, :embed_workflow, :save_workflow_as_json, :counter,
        :time_format, :show_preview
      output :hashes, :a1111_params
    end
  end
end
