module Comfy
  class DiffusionModel
    class HomoSimileIlxl < Comfy::DiffusionModel
      label 'HomoSimile ILXL'

      checkpoint 'HomoSimile-ILXL_v1.safetensors'
    end
  end
end
