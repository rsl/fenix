module Comfy
  module Nodes
    # The Image Saver suite's metadata builder: the values the save node
    # embeds and resolves its %filename tokens from. Without a wired
    # metadata object the save node falls back to hardcoded defaults
    # (steps 20, cfg 7.0, scheduler 'normal') — and every token in the
    # filename lies about the render.
    class ImageSaverMetadata < Comfy::Node
      class_type 'Image Saver Metadata'

      widget :positive, :negative, :width, :height, :seed_value, :steps, :cfg,
        :sampler_name, :scheduler_name
      output :metadata
    end
  end
end
