module Comfy
  module Nodes
    class BasicScheduler < Comfy::Node
      class_type 'BasicScheduler'

      input :model
      widget :scheduler, :steps, :denoise
      output :sigmas
    end
  end
end
