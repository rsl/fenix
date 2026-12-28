# Comfy::Metacomponent is one role stage composed from a family recipe:
# ordered piece entries chained by their consumed ports — a piece's port
# resolves to the most recent preceding producer, else the metacomponent's
# own consumed port — and baked with the entry's param values (piece
# default < supplied entry value). It answers the component surface the
# Linker and form read: nodes, produced, consumed, knob_seeds.
module Comfy
  class Metacomponent
    PARAM_PLACEHOLDER = /\A\{ param : ([a-z_]+) \}\z/x

    def self.build(entries, consumed:, produced:)
      new(entries, consumed: consumed, produced: produced)
    end

    attr_reader :nodes, :produced, :consumed, :knob_seeds

    def initialize(entries, consumed:, produced:)
      @consumed = Array(consumed).map(&:to_sym)
      @nodes = {}
      @knob_seeds = {}
      producers = {}
      entries.each { |entry| compose(entry, producers) }
      @produced = produced.to_h do |role_port, piece_port|
        [role_port.to_sym, producer_for(producers, piece_port.to_sym)]
      end
    end

    private

    def compose(entry, producers)
      piece = Comfy::Piece.resolve(entry.fetch(:piece))
      role = claim_role(entry.fetch(:as))
      @nodes[role] = stage_node(piece, role, entry[:values], producers)
      @knob_seeds = @knob_seeds.merge(piece.knob_seeds)
      piece.produced.each_key do |port|
        producers[port.to_sym] = { role: role, output: output_port(piece, port) }
      end
    end

    def claim_role(role_name)
      role = role_name.to_sym
      raise(ArgumentError, "duplicate entry #{ role.inspect }") if @nodes.key?(role)

      role
    end

    def stage_node(piece, role, values, producers)
      declaration = single_node(piece)
      supplied = piece.param_defaults.merge(symbolized_values(values))
      {
        binding: declaration[:binding],
        fields: declaration[:fields].to_h do |field, value|
          [field, baked_value(value, role, supplied, producers)]
        end,
      }
    end

    # Every piece is one node: its internal node name is irrelevant once
    # merged — the entry's `as` names the node in the stage.
    def single_node(piece)
      raise(ArgumentError, "#{ piece } is not a single-node piece") unless piece.nodes.size == 1

      piece.nodes.values.first
    end

    def symbolized_values(values) = Hash(values).to_h { |name, value| [name.to_sym, value] }

    def baked_value(value, role, supplied, producers)
      case value
      when Comfy::Components::PortReference
        baked_port(value, role, producers)
      when String
        baked_placeholder(value, supplied)
      else
        value
      end
    end

    def baked_port(reference, role, producers)
      port = reference.port.to_sym
      return Comfy::Components::PortReference.new(port: port, from_node: role) if reference.from_node

      producer = producers[port]
      if producer
        return Comfy::Components::PortReference.new(port: producer[:output], from_node: producer[:role])
      end

      raise(ArgumentError, "#{ role } consumes undeclared port #{ port.inspect }") if @consumed.exclude?(port)

      Comfy::Components::PortReference.new(port: port)
    end

    # The binding output name for a piece's produced port: link ports can
    # be aliases (positive_conditioning on a CLIPTextEncode whose one
    # output is conditioning), and the Linker addresses slots by the
    # binding's own output name.
    def output_port(piece, port)
      node = piece.nodes.fetch(piece.produced.fetch(port))
      outputs = node[:binding].outputs
      return port if outputs.include?(port)
      return outputs.first if outputs.size == 1

      raise(ArgumentError, "#{ piece }: #{ port.inspect } is not an output of #{ node[:binding] }")
    end

    def baked_placeholder(value, supplied)
      match = PARAM_PLACEHOLDER.match(value)
      return value unless match

      name = match[1].to_sym
      supplied.key?(name) ? supplied[name] : value
    end

    def producer_for(producers, piece_port)
      producers.fetch(piece_port) { raise(ArgumentError, "no piece produces #{ piece_port.inspect }") }[:role]
    end
  end
end
