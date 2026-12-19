# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Comfy::FormSpec do
  describe '.define' do
    it 'builds groups and knobs from the DSL' do
      spec = described_class.define do
        group :idea, label: 'Idea', open: true do
          text :prompt, rows: 4
        end

        group :size, label: 'Size' do
          number :width, bounds: 512..2048, step: 64, default: 1024
        end
      end

      expect(spec.groups.map(&:key)).to eq(%i[idea size])
      expect(spec.groups.first.open).to be(true)
      expect(spec.find(:prompt)).to have_attributes(kind: :text, rows: 4)
      expect(spec.find(:width)).to have_attributes(kind: :number, bounds: 512..2048, step: 64, default: 1024)
    end

    it 'derives knob labels from keys' do
      spec = described_class.define do
        group :idea, label: 'Idea' do
          text :expanded_prompt
        end
      end

      expect(spec.find(:expanded_prompt).label).to eq('Expanded prompt')
    end

    it 'raises when knobs are declared outside a group' do
      expect { described_class.define { text :orphan } }
        .to raise_error(ArgumentError, /inside a group/)
    end

    it 'raises on duplicate knob keys across groups' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            text :shared
          end

          group :two, label: 'Two' do
            text :shared
          end
        end
      end.to raise_error(ArgumentError, /duplicate knob keys: shared/)
    end

    it 'raises on an unknown kind' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            color :accent
          end
        end
      end.to raise_error(NoMethodError)
    end
  end

  describe 'kind vocabulary' do
    it 'rejects another kind\'s attributes on a text knob' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            text :note, min: 1
          end
        end
      end.to raise_error(ArgumentError)
    end

    it 'requires min, max, and step on a number knob' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            number :count
          end
        end
      end.to raise_error(ArgumentError)
    end

    it 'requires a default on a required number knob but not an optional one' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            number :count, bounds: 0..10, step: 1
          end
        end
      end.to raise_error(ArgumentError, /required knob needs a default/)

      described_class.define do
        group :one, label: 'One' do
          number :pin, bounds: 0..10, step: 1, optional: true
        end
      end
    end

    it 'requires a select default to be one of the options' do
      expect do
        described_class.define do
          group :one, label: 'One' do
            select :kind, options: %i[a b], default: :c
          end
        end
      end.to raise_error(ArgumentError, /default must be one of the options/)
    end

    it 'builds the seed kind as inherently optional with no default' do
      spec = described_class.define do
        group :one, label: 'One' do
          seed :pin
        end
      end

      expect(spec.find(:pin)).to have_attributes(kind: :seed, optional: true, default: nil)
    end
  end
end
