# The t2i form spec, built per model: the fixed workflow knobs (model
# select from active rows, prompt, loras, aspect/resolution/seed, batch,
# post) plus the model family's voice knobs in the Settings group, kinds
# and defaults from the family declarations. Keys are form-level names
# that map onto Comfy::Runs::T2I at submit: idea → base_prompt,
# expander/depth → columns, aspect/resolution → derived width/height,
# sampler/scheduler → sampler_name/scheduler_name, seed → the run's seed
# column, loras and triggers → the structured params. The shift knob's
# visibility happens at the model-switch seam, where the draft's model is
# known.
module Comfy
  module FormSpecs
    module T2I
      # The summary keys the collapsed Settings face shows: geometry
      # always, plus the voice knobs the family declares from the
      # standing pair.
      SUMMARY_VOICE_KEYS = %i[steps cfg].freeze

      # The print-finishing knobs: fixed workflow knobs whose form keys
      # ARE the param names — the form's Print finishing group and the
      # params bag's post vocabulary read one declaration.
      POST_KNOBS = [
        Knobs::Toggle.new(key: :sharpen_on, default: true),
        Knobs::Number.new(
          key: :sharpen_amount,
          bounds: 0.0..150.0,
          step: 1,
          default: Comfy::Components::Sharpening::DEFAULT_AMOUNT,
        ),
        Knobs::Toggle.new(key: :halation_on, default: true),
        Knobs::Select.new(
          key: :halation_preset,
          options: Comfy::Runs::T2I::Parameters::PRESETS,
          default: Comfy::Components::Halation::DEFAULT_PRESET,
        ),
        Knobs::Number.new(
          key: :halation_strength,
          bounds: 0.0..1.0,
          step: 0.05,
          default: Comfy::Components::Halation::DEFAULT_STRENGTH,
        ),
        Knobs::Toggle.new(key: :grain_on, default: true),
        Knobs::Number.new(
          key: :grain_weight,
          bounds: 0.0..1.0,
          step: 0.05,
          default: Comfy::Components::Grain::DEFAULT_WEIGHT,
        ),
        Knobs::Toggle.new(key: :dither_on, default: false),
        Knobs::Number.new(
          key: :dither_strength,
          bounds: 0.0..1.0,
          step: 0.01,
          default: Comfy::Components::Dither::DEFAULT_STRENGTH,
        ),
      ].freeze

      # :reek:TooManyStatements -- the spec IS a declaration block;
      # splitting it would scatter the vocabulary.
      # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength -- the
      # declaration block's size IS the vocabulary.
      def self.build(model)
        voice_knobs = model.family.voice_knob_specs
        summary = %i[aspect resolution] + (voice_knobs.map(&:key) & SUMMARY_VOICE_KEYS)

        FormSpec.define do
          group :model, label: 'Model', open: true do
            select :model,
              options: Comfy::Model.select_options,
              labels: Comfy::Model.labels,
              default: Comfy::Model::DEFAULT_SLUG
          end

          group :prompt, label: 'Prompt', open: true do
            text :idea, rows: 4
            select :expander, options: %i[none natural_language tags ideogram], default: :natural_language, half: true
            select :depth, options: %i[lean robust], default: :lean, half: true
          end

          group :loras, label: 'LoRAs' do
            list :loras
          end

          group :settings, label: 'Settings', summary: summary do
            select :aspect, options: %w[1:1 5:4 4:5 3:2 2:3 16:9 9:16 21:9 9:21 4:3 3:4], default: '4:5', half: true
            select :resolution, options: [1024, 1280, 1536, 2048], default: 2048, half: true
            seed :seed
            voice_knobs.each { |knob| add_knob(knob) }
          end

          group :batch_queue, label: 'Batch', inline: true do
            select :batch, options: %w[1 2 4 8 16], default: '1'
          end

          # The print-finishing zone — one fold, not four: sharpening,
          # halation, grain, and dither nested into the same body (the
          # plan's phase 9 shape). Each stage opens a toggle cell; the
          # knobs that follow it render inline in that cell until the next
          # toggle. Stage defaults follow chimera's chain: sharpening/
          # halation/grain on, dither off — the dither is a banding fix,
          # applied when a print needs it. The amount cap is the box's own
          # max (150); past it the save silently drops (chimera's
          # sharpen_max note).
          group :post, label: 'Print finishing' do
            POST_KNOBS.each { |knob| add_knob(knob) }
          end
        end
      end
    end
  end
end
