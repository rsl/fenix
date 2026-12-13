# Comfy::Node binds one ComfyUI node class: its class_type, the connection
# slots it takes, the widget fields it sets, and the outputs it produces.
# Dumb and verifiable — the drift task diffs these bindings against the
# box's /object_info so drift is visible without running anything.
# Contract raises are ArgumentError, like every other boundary in the app.
module Comfy
  # Bindings subclass this class, so Node must stay a class rather than
  # the module StaticClass prefers.
  # rubocop:disable-next Style/StaticClass
  class Node
    def self.class_type(name=nil)
      @class_type = name if name
      @class_type || raise(ArgumentError, "#{ self } declares no class_type")
    end

    def self.input(*names)
      @inputs = (@inputs || []).concat(names)
    end

    def self.output(*names)
      @outputs = (@outputs || []).concat(names)
    end

    def self.widget(*names)
      @widgets = (@widgets || []).concat(names)
    end

    def self.inputs = @inputs || []
    def self.outputs = @outputs || []
    def self.widgets = @widgets || []
  end
end
