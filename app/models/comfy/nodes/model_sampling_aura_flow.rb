module Comfy
  module Nodes
    class ModelSamplingAuraFlow < Comfy::Node
      class_type 'ModelSamplingAuraFlow'

      input :model
      widget :shift, :sampling
      output :model
    end
  end
end
