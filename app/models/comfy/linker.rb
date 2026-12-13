# Comfy::Linker turns a composition + a diffusion model + run values into
# the API-format graph /prompt consumes. Pure: declarations in, JSON-shaped
# hash out, no I/O. Node ids are stable "stage.node" strings so the save
# node's id survives across runs. Every unresolved placeholder, unknown
# knob/param, and unwired consumption raises ArgumentError.
module Comfy
  class Linker
    PLACEHOLDER = /\A\{ (?<kind>knob|param|source) : (?<name>[a-z_]+) \}\z/x

    def self.call(composition, model:, knobs: {}, params: {}, sources: {})
      new(composition, model, knobs, params, sources).graph
    end

    def initialize(composition, model, knobs, params, sources)
      @composition = composition
      @model = model
      @knobs = knobs
      @params = model.preset_values.merge(params)
      @sources = sources
    end

    def graph
      stages.each_with_object({}) do |(stage_name, component_class), graph|
        component_class.nodes.each do |node_name, instance|
          graph["#{ stage_name }.#{ node_name }"] = {
            class_type: instance[:binding].class_type,
            inputs: resolved_fields(stage_name, instance),
          }
        end
      end
    end

    private

    def stages
      @stages ||= { @composition.load_role => @model.loader_component }
        .merge(@composition.components)
    end

    def resolved_fields(stage_name, instance)
      instance[:fields].to_h do |field, value|
        [field, resolved_value(stage_name, value)]
      end
    end

    def resolved_value(stage_name, value)
      case value
      when Comfy::Component::PortReference
        link_target(stage_name, value)
      when String
        value.match?(PLACEHOLDER) ? placeholder_target(stage_name, value) : value
      else
        value
      end
    end

    # A consumed port resolves through the composition's wiring; an
    # intra-component reference (from_node given) stays inside the stage.
    def link_target(stage_name, reference)
      return internal_target(stage_name, reference) if reference.from_node

      wired_target(stage_name, reference)
    end

    def internal_target(stage_name, reference)
      target_node = stages[stage_name].nodes.fetch(reference.from_node)

      [
        "#{ stage_name }.#{ reference.from_node }",
        target_node[:binding].outputs.index(reference.port),
      ]
    end

    def wired_target(stage_name, reference)
      wire = wire_for(stage_name, reference.port)
      source_name, source_port = wire[:from].split('.')
      source_stage = stages.fetch(source_name.to_sym)
      produced_node, source_instance = produced_in(source_stage, source_port)

      [
        "#{ source_name }.#{ produced_node }",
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

    def produced_in(stage, port)
      produced_node = stage.produced.fetch(port.to_sym)

      [produced_node, stage.nodes.fetch(produced_node)]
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
