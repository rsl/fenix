# A reference inside a component's node fields: either a consumed port —
# filled by composition wiring — or an internal reference to a sibling
# node's output. The linker resolves both to concrete node ids.
module Comfy
  module Components
    class PortReference
      attr_reader :port, :from_node

      def initialize(port:, from_node: nil)
        @port = port
        @from_node = from_node
        freeze
      end
    end
  end
end
