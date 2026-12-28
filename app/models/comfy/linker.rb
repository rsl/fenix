# Comfy::Linker turns a composition + a model row + run values into
# the API-format graph /prompt consumes. Pure: declarations in, JSON-shaped
# hash out, no I/O. Node ids are stable "stage.node" strings so the save
# node's id survives across runs. Every unresolved placeholder, unknown
# knob/param, and unwired consumption raises ArgumentError. One dynamic
# shape: a component may answer nodes_for(params) instead of declaring
# static nodes — the loose-LoRA chain is the consumer. A dynamic
# stage that resolves to no nodes passes its produced ports through to
# whatever wires into the stage, so emptiness lives in params and the
# composition never branches.
module Comfy
  # :reek:DataClump -- (source_name, source_port) is the linker's
  # universal addressing vocabulary, structural across the resolution
  # methods, not an accidental pairing; a struct for two strings is
  # premature generalization.
  class Linker
    PLACEHOLDER = /\A\{ (?<kind>knob|param|source) : (?<name>[a-z_]+) \}\z/x

    def self.call(composition, model:, knobs: {}, params: {}, sources: {})
      new(composition, model, knobs, params, sources).graph
    end

    def initialize(composition, model, knobs, params, sources)
      @composition = composition
      @model = model
      @knobs = knobs
      @params = model.voice_params.merge(params)
      @sources = sources
    end

    def graph
      stages.each_with_object({}) do |(stage_name, _component_class), graph|
        nodes_for(stage_name).each do |node_name, instance|
          graph["#{ stage_name }.#{ node_name }"] = {
            class_type: instance[:binding].class_type,
            inputs: resolved_fields(stage_name, instance),
          }
        end
      end
    end

    private

    def stages
      @stages ||= @composition.roles.index_with { |role_name| role_stage(role_name) }
        .merge(@composition.components)
    end

    # A role stage: the family's recipe composed into one metacomponent,
    # with the model row's piece selection applied, its loader file
    # filling the base loader piece's file param, and the role's ports
    # read from the composition's wiring.
    def role_stage(role_name)
      Comfy::Metacomponent.build(
        role_entries(role_name),
        consumed: role_ports(role_name, :to),
        produced: role_ports(role_name, :from).to_h { |port| [port, port] },
      )
    end

    def role_entries(role_name)
      family = @model.family
      tweaks = @model.piece_tweaks(role_name)
      entries = family.entries(role_name).filter_map do |entry|
        tweak = tweaks[entry[:as].to_s]
        next if tweak && tweak['enabled'] == false

        { piece: entry[:piece], as: entry[:as], values: entry_values(entry, tweak) }
      end
      role_name == :load ? fill_loader_file(entries) : entries
    end

    def entry_values(entry, tweak)
      tweak ? entry[:values].merge(tweak['values'] || {}) : entry[:values]
    end

    def fill_loader_file(entries)
      base = @model.family.base_loader_piece
      param = base.file_param.to_s
      entries.map do |entry|
        next entry unless Comfy::Piece.resolve(entry[:piece]) == base

        entry.merge(values: entry[:values].merge(param => @model.loader_file))
      end
    end

    def role_ports(role_name, end_name)
      @composition.wires.filter_map do |wire|
        stage, port = wire[end_name].split('.')
        port.to_sym if stage == role_name.to_s
      end
    end

    # The node set a stage contributes to this particular link: static
    # declarations, or the component's per-link computation.
    # :reek:ManualDispatch -- the nodes_for hook IS the dynamic-stage
    # protocol; a polymorphic wrapper would be a module for one
    # implementer (no premature generalization).
    def nodes_for(stage_name)
      stage = stages.fetch(stage_name)
      @stage_nodes ||= {}
      @stage_nodes[stage_name] ||= if stage.respond_to?(:nodes_for)
        stage.nodes_for(@params)
      else
        stage.nodes
      end
    end

    def resolved_fields(stage_name, instance)
      instance[:fields].to_h do |field, value|
        [field, resolved_value(stage_name, value)]
      end
    end

    def resolved_value(stage_name, value)
      case value
      when Comfy::Components::PortReference
        link_target(stage_name, value)
      when String
        brace_bearing?(value) ? placeholder_target(stage_name, value) : value
      else
        value
      end
    end

    # Any literal carrying a brace is placeholder intent — a valid one
    # resolves, a malformed one raises inside placeholder_target.
    def brace_bearing?(value)
      value.include?('{') || value.include?('}')
    end

    # A consumed port resolves through the composition's wiring; an
    # intra-component reference (from_node given) stays inside the stage.
    def link_target(stage_name, reference)
      return internal_target(stage_name, reference) if reference.from_node

      wired_target(stage_name, reference)
    end

    def internal_target(stage_name, reference)
      target_node = nodes_for(stage_name).fetch(reference.from_node)

      [
        "#{ stage_name }.#{ reference.from_node }",
        target_node[:binding].outputs.index(reference.port),
      ]
    end

    def wired_target(stage_name, reference)
      wire = wire_for(stage_name, reference.port)
      source_name, source_port = wire[:from].split('.')
      origin_name, produced_node, source_instance = produced_in(source_name, source_port)

      [
        "#{ origin_name }.#{ produced_node }",
        source_instance[:binding].outputs.index(source_port.to_sym),
      ]
    end

    def wire_for(stage_name, port)
      wire = @composition.wires.detect do |candidate|
        candidate[:to] == "#{ stage_name }.#{ port }"
      end
      raise(ArgumentError, "#{ stage_name }.#{ port } is consumed but never wired") unless wire

      wire
    end

    # The [stage, node, instance] in the source chain producing `port`,
    # plus its instance. A dynamic stage with no nodes produces nothing
    # itself — pass through to whatever wires into the stage for that
    # port, keeping the ORIGIN stage: the node id must name where the
    # node actually lives, not the pass-through hop.
    # :reek:ManualDispatch -- the nodes_for hook IS the dynamic-stage
    # protocol (same dispatch as nodes_for above).
    # :reek:DataClump -- (source_name, source_port) is the linker's
    # universal addressing vocabulary, structural across the resolution
    # methods, not an accidental pairing; a struct for two strings is
    # premature generalization.
    def produced_in(source_name, source_port)
      nodes = nodes_for(source_name.to_sym)

      return passthrough_source(source_name, source_port) if nodes.empty?

      stage = stages.fetch(source_name.to_sym)
      if stage.respond_to?(:nodes_for)
        dynamic_produced(source_name, source_port, nodes)
      else
        static_produced(source_name, source_port, stage, nodes)
      end
    end

    # The chain semantic: the stage outputs from the LAST node producing
    # the port, not the first.
    def dynamic_produced(source_name, source_port, nodes)
      produced_node, instance = nodes.to_a.rfind do |_, candidate|
        candidate[:binding].outputs.include?(source_port.to_sym)
      end
      raise(ArgumentError, "#{ source_name } produces no #{ source_port }") unless produced_node

      [source_name, produced_node, instance]
    end

    def static_produced(source_name, source_port, stage, nodes)
      produced_node = stage.produced.fetch(source_port.to_sym)

      [source_name, produced_node, nodes.fetch(produced_node)]
    end

    def passthrough_source(source_name, source_port)
      wire = wire_for(source_name, source_port)
      upstream_name, upstream_port = wire[:from].split('.')

      produced_in(upstream_name, upstream_port)
    end

    def placeholder_target(stage_name, placeholder)
      match = PLACEHOLDER.match(placeholder)
      raise(ArgumentError, "#{ stage_name }: malformed placeholder #{ placeholder.inspect }") unless match

      kind = match[:kind].to_sym
      name = match[:name].to_sym
      supply = { knob: @knobs, param: @params, source: @sources }[kind]

      raise(ArgumentError, "#{ stage_name }: unknown #{ kind } #{ name.inspect }") unless supply.key?(name)

      supply[name]
    end
  end
end
