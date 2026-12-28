# Comfy::Component is a named graph fragment: node instances wired
# internally, ports consumed from composition wiring or produced upward,
# and knob seeds declared downward (default/min/max/step only — no
# presentation, the form layer owns that). Specificity is the law:
# model differences are sibling classes, never variants. The class body
# is ordinary Ruby — each declaration is a class method call recording
# into class instance variables, read-only after load.
module Comfy
  # Subclasses (fragments) declare via these class methods, so it must
  # stay a class rather than the module StaticClass prefers.
  # rubocop:disable-next Style/StaticClass
  class Component
    def self.knob_seed(name, default:, min:, max:, step:)
      @knob_seeds = (@knob_seeds || {}).merge(
        name => { default: default, min: min, max: max, step: step },
      )
    end

    def self.knob_seeds = @knob_seeds || {}

    # A piece's param default: the value a {param:} placeholder bakes
    # when no family entry or model tweak overrides it.
    def self.param_default(name, value)
      @param_defaults = (@param_defaults || {}).merge(name => value)
    end

    def self.param_defaults = @param_defaults || {}

    # Ports this fragment takes from composition wiring.
    def self.consumes(*ports)
      @consumed = (@consumed || []).concat(ports)
    end

    # Ports this fragment produces upward, and the internal node each
    # comes from.
    def self.produces(port, from:)
      @produced = (@produced || {}).merge(port => from)
    end

    def self.consumed = @consumed || []
    def self.produced = @produced || {}

    # A node instance: a Comfy::Node binding class plus its fields —
    # literals, {knob:}/{param:} placeholders, or PortReferences.
    def self.node(name, binding, fields={})
      @nodes = (@nodes || {}).merge(name => { binding: binding, fields: fields })
    end

    def self.nodes = @nodes || {}

    # A loader piece's file param — the param a model row's loader_file
    # fills.
    def self.file_param(name=nil)
      name ? @file_param = name : @file_param
    end

    # The /object_info input list the loader's file discovery reads.
    def self.discovery_input(name=nil)
      name ? @discovery_input = name : @discovery_input
    end

    def self.port(name, from: nil)
      Components::PortReference.new(port: name, from_node: from)
    end
  end
end
