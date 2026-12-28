# The loose-LoRA chain: one LoRALoader per params entry, chained
# model→clip through each in run order, single strength applying to both
# weights. The stage computes its nodes per link (nodes_for) — a
# variable-length chain cannot be a static declaration. With no loras the
# stage contributes no nodes and the linker passes model/clip straight
# through to what wires in: emptiness lives in params, never in a
# composition branch.
module Comfy
  module Components
    class LoRAChain < Comfy::Component
      consumes :model, :clip
      # No static produces declaration: with the per-link node set, the
      # ports are produced by whatever node the chain ends on (or passed
      # through when empty) — the linker resolves dynamic stages by
      # scanning their nodes' outputs.

      def self.nodes_for(params)
        entries = params[:loras] || []
        entries.each_with_index.to_h { |entry, index| [:"lora_#{ index }", chain_node(entry, index)] }
      end

      # One LoRALoader wired from its upstream: the first entry consumes
      # the stage's wired ports; the rest chain off the previous node.
      def self.chain_node(entry, index)
        upstream = index.zero? ? nil : :"lora_#{ index - 1 }"
        {
          binding: Comfy::Nodes::LoRALoader,
          fields: {
            model: upstream ? port(:model, from: upstream) : port(:model),
            clip: upstream ? port(:clip, from: upstream) : port(:clip),
            lora_name: entry.fetch(:name),
            strength_model: entry.fetch(:strength),
            strength_clip: entry.fetch(:strength),
          },
        }
      end
    end
  end
end
