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

    def self.port(name, from: nil)
      PortReference.new(port: name, from_node: from)
    end
  end
end
