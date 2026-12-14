# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Composition do
  describe Comfy::Composition::T2I do
    it 'declares the load role and the concrete components in graph order' do
      expect(described_class.load_role).to eq(:load)
      expect(described_class.components.keys).to eq(%i[loras latent sample decode sharpen halation grain dither save])
    end

    it 'wires the graph end to end' do
      expect(described_class.wires).to eq([
        { from: 'load.model',    to: 'loras.model' },
        { from: 'load.clip',     to: 'loras.clip' },
        { from: 'loras.model',   to: 'sample.model' },
        { from: 'loras.clip',    to: 'sample.clip' },
        { from: 'load.vae',      to: 'decode.vae' },
        { from: 'latent.latent', to: 'sample.latent' },
        { from: 'sample.latent', to: 'decode.latent' },
        { from: 'decode.images',   to: 'sharpen.images' },
        { from: 'sharpen.images',  to: 'halation.images' },
        { from: 'halation.images', to: 'grain.images' },
        { from: 'grain.images',    to: 'dither.images' },
        { from: 'dither.images',   to: 'save.images' },
      ])
    end

    it 'owns the knob vocabulary the form layer will reference' do
      expect(described_class.knob_names).to eq(%i[width height])
    end

    it 'covers every knob seed its components declare' do
      declared = described_class.components.values.flat_map { |klass| klass.knob_seeds.keys }

      expect(declared).to match_array(described_class.knob_names)
    end

    it 'wires only ports its components actually expose' do
      described_class.wires.each do |edge|
        source_name, source_port = edge[:from].split('.')
        target_name, target_port = edge[:to].split('.')
        next if source_name == described_class.load_role.to_s

        source = described_class.components[source_name.to_sym]
        target = described_class.components[target_name.to_sym]

        # A dynamic stage's produced ports come from its per-link nodes —
        # its contract is the pass-through: it consumes exactly the ports
        # it names as produced, and emptiness resolves upstream.
        if source.respond_to?(:nodes_for)
          expect(source.consumed).to include(source_port.to_sym), edge[:from]
        else
          expect(source.produced).to include(source_port.to_sym), edge[:from]
        end
        expect(target.consumed).to include(target_port.to_sym), edge[:to]
      end
    end

    it 'wires the load role to ports the model loader produces' do
      loader = Comfy::DiffusionModel::Krea2.loader_component

      described_class.wires.select { |edge| edge[:from].start_with?("#{ described_class.load_role }.") }
        .each do |edge|
          port = edge[:from].split('.').second

          expect(loader.produced).to include(port.to_sym), edge[:from]
        end
    end

    it 'fills every consumption the components declare' do
      described_class.wires.each do |edge|
        target_name, = edge[:to].split('.')
        next unless (component = described_class.components[target_name.to_sym])

        component.consumed.each do |port|
          wired = described_class.wires.any? { |edge| edge[:to] == "#{ target_name }.#{ port }" }

          expect(wired).to be(true), "#{ target_name }.#{ port } is consumed but never wired"
        end
      end
    end
  end
end
