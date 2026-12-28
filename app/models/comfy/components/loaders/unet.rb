module Comfy
  module Components
    module Loaders
      # A raw diffusion model file — the Krea 2 family's base loader. The
      # file name rides as a param: a model row's loader_file fills it.
      class UNET < Comfy::Component
        file_param :unet_name
        discovery_input :unet_name

        node :unet, Comfy::Nodes::UNETLoader,
          unet_name: '{param:unet_name}',
          weight_dtype: 'default'

        produces :model, from: :unet
      end
    end
  end
end
