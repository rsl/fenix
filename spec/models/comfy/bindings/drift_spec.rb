# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::Bindings::Drift do
  let(:object_info) do
    {
      'UNETLoader' => {
        'input' => {
          'required' => { 'unet_name' => [['a.safetensors'], {}], 'weight_dtype' => [['default'], {}] },
        },
        'output' => ['MODEL'],
        'output_name' => ['MODEL'],
      },
      'CLIPLoader' => {
        'input' => {
          'required' => { 'clip_name' => [['x.safetensors'], {}], 'type' => [['krea2'], {}] },
          'optional' => { 'device' => [['default'], {}] },
        },
        'output' => ['CLIP'],
        'output_name' => ['CLIP'],
      },
      'VAELoader' => {
        'input' => { 'required' => { 'vae_name' => [['ae.safetensors'], {}] } },
        'output' => ['VAE'],
        'output_name' => ['VAE'],
      },
    }
  end

  it 'flags no ghost or slot drift when the real bindings match the fragment' do
    matched = Comfy::Node.descendants.select { |binding| object_info.key?(binding.class_type) }
    findings = described_class.call(matched, object_info)

    expect(findings.map { |finding| finding[:category] })
      .not_to include(:ghost_class_type, :slot_drift)
  end

  it 'flags a ghost class_type when /object_info lacks the binding' do
    unknown = Class.new(Comfy::Node) do
      def self.name = 'Comfy::Nodes::GhostTest'
      def self.class_type = 'NotARealNode'
      def self.inputs = []
      def self.widgets = []
      def self.outputs = [:anything]
    end

    findings = described_class.call([unknown], object_info)

    expect(findings).to include(
      category: :ghost_class_type,
      binding: 'Comfy::Nodes::GhostTest',
      detail: a_string_including('NotARealNode'),
    )
  end

  it 'flags slot drift when a bound slot vanishes from /object_info' do
    stale = object_info.merge(
      'VAELoader' => {
        'input' => { 'required' => { 'vae_file' => [['ae.safetensors'], {}] } },
        'output' => ['VAE'],
        'output_name' => ['VAE'],
      },
    )

    findings = described_class.call([Comfy::Nodes::VAELoader], stale)

    expect(findings).to include(
      category: :slot_drift,
      binding: 'Comfy::Nodes::VAELoader',
      detail: a_string_including('"vae_name"'),
    )
  end

  it 'notes optional slots our binding binds as informational' do
    findings = described_class.call([Comfy::Nodes::CLIPLoader], object_info)

    expect(findings).to include(
      category: :optional_slot,
      binding: 'Comfy::Nodes::CLIPLoader',
      detail: a_string_including('device'),
    )
  end

  it 'flags a binding that connects nothing' do
    hollow = Class.new(Comfy::Node) do
      def self.name = 'Comfy::Nodes::HollowTest'
      def self.class_type = 'HollowTest'
      def self.inputs = []
      def self.widgets = []
      def self.outputs = []
    end

    findings = described_class.call([hollow], object_info)

    expect(findings).to include(
      a_hash_including(category: :empty_binding, binding: 'Comfy::Nodes::HollowTest'),
    )
  end

  describe '.report' do
    it 'renders grouped markdown and a clean line when there is no drift' do
      expect(described_class.report([])).to eq("No drift. Bindings match /object_info.\n")
    end

    it 'groups findings under category headers' do
      findings = [
        { category: :ghost_class_type, binding: 'A', detail: 'gone' },
        { category: :slot_drift, binding: 'B', detail: 'moved' },
      ]

      report = described_class.report(findings)

      expect(report).to include('Ghost class types').and include('- A: gone')
      expect(report).to include('Slot drift').and include('- B: moved')
    end
  end
end
