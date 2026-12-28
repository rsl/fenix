# Comfy::Composition wires component instances into a full run graph.
# The whole graph's shape reads from one file: the roles (filled by the
# run's family recipe through the Linker), the concrete components, the
# wiring between them, and the knob vocabulary the composition exposes
# downward — the closure of its components' knob seeds, which the form
# layer references.
module Comfy
  # Subclasses (compositions) declare via these class methods, so it must
  # stay a class rather than the module StaticClass prefers.
  # rubocop:disable-next Style/StaticClass
  class Composition
    # A role is a stage the run's family recipe fills — a metacomponent
    # built per link, not a fixed component.
    def self.role(name)
      @roles = (@roles || []) << name.to_sym
    end

    def self.component(name, component_class)
      @components = (@components || {}).merge(name => component_class)
    end

    def self.wire(from:, to:)
      @wires = (@wires || []) << { from: from, to: to }
    end

    def self.knob_vocabulary(*names)
      @knob_names = names
    end

    def self.roles = @roles || []
    def self.components = @components || {}
    def self.wires = @wires || []
    def self.knob_names = @knob_names || []
  end
end
