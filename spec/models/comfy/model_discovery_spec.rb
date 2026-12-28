# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::ModelDiscovery do
  let(:krea) { Comfy::Family.find_by!(name: 'Krea 2') }
  let(:illustrious) { Comfy::Family.find_by!(name: 'Illustrious') }
  let(:payload) do
    {
      'UNETLoader' => {
        'input' => { 'required' => { 'unet_name' => [['krea 2/raw.safetensors', 'fresh_unet.safetensors'], {}] } },
      },
      'CheckpointLoaderSimple' => {
        'input' => { 'required' => { 'ckpt_name' => [['HomoSimile-NAIXL_v7.09.safetensors', 'new_ckpt.safetensors'], {}] } },
      },
    }
  end
  let(:client) { double(object_info: payload) }

  describe '.files_for' do
    it 'reads the list under the family loader input' do
      expect(described_class.files_for(krea, client)).to eq(['krea 2/raw.safetensors', 'fresh_unet.safetensors'])
      expect(described_class.files_for(illustrious, client))
        .to eq(['HomoSimile-NAIXL_v7.09.safetensors', 'new_ckpt.safetensors'])
    end

    it 'reads as none for a family with no loader piece and for an unreachable box with no cache' do
      empty = Comfy::Family.new(name: 'Empty', recipe: {})
      failing = double('failing')
      allow(failing).to receive(:object_info).and_raise(Comfy::Clients::Unavailable)

      expect(described_class.files_for(empty, client)).to eq([])
      expect(described_class.files_for(krea, failing)).to eq([])
    end
  end

  describe '.unregistered' do
    it 'returns files with no active model row paired with their family' do
      entries = described_class.unregistered(client)

      expect(entries.map { |entry| [entry[:family].name, entry[:file]] }).to eq([
        ['Krea 2', 'fresh_unet.safetensors'],
        ['Illustrious', 'new_ckpt.safetensors'],
      ])
    end

    it 'offers a retired row file again' do
      Comfy::Model.resolve('homosimile_naixl').discard!

      entries = described_class.unregistered(client)

      expect(entries.map { |entry| entry[:file] }).to include('HomoSimile-NAIXL_v7.09.safetensors')
    end
  end

  describe 'the object_info cache' do
    let(:store) { ActiveSupport::Cache::MemoryStore.new }

    before { allow(Rails).to receive(:cache).and_return(store) }

    it 'fetches once when cold and serves the cached copy after' do
      expect(described_class.object_info(client)).to eq(payload)
      expect(described_class.object_info(client)).to eq(payload)
      expect(client).to have_received(:object_info).once
    end

    it 'falls back to the last good copy when a later fetch fails after expiry' do
      described_class.object_info(client)
      store.delete(described_class::CACHE_KEY)
      failing = double('failing')
      allow(failing).to receive(:object_info).and_raise(Comfy::Clients::Error)

      expect(described_class.object_info(failing)).to eq(payload)
    end

    it 'returns nil when nothing has ever landed and the box is unreachable' do
      failing = double('failing')
      allow(failing).to receive(:object_info).and_raise(Comfy::Clients::BoxFailure)

      expect(described_class.object_info(failing)).to be_nil
    end

    it 'drops the TTL entry on refresh! so the next read refetches, keeping the last good copy' do
      described_class.object_info(client)
      described_class.refresh!

      expect(store.read(described_class::CACHE_KEY)).to be_nil
      expect(store.read(described_class::LAST_GOOD_KEY)).to eq(payload)
    end
  end
end
