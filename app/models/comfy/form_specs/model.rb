# The model row's wizard form spec: identity (name, slug, family), the
# loader file (a select over the box's scanned files when any are known,
# a text field otherwise), and the LoRA scope fields. Built per record so
# the options carry the live families and files.
module Comfy
  module FormSpecs
    module Model
      # :reek:TooManyStatements -- the spec IS a declaration block;
      # splitting it would scatter the vocabulary.
      # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength -- the
      # declaration block's size IS the vocabulary.
      def self.build(model, families:, files:)
        family_options = families.map(&:id)
        family_labels = families.to_h { |family| [family.id.to_s, family.name] }
        loader = loader_knob(model, files)
        FormSpec.define do
          group :identity, label: 'Model', open: true do
            text :name
            text :slug
            select :family_id,
              options: family_options,
              labels: family_labels,
              default: model.family_id || family_options.first
          end
          group :loader, label: 'Loader', open: true do
            add_knob(loader)
          end
          group :lora_scope, label: 'LoRA scope' do
            text :lora_folder_root, optional: true
            text :lora_training_marker, optional: true
          end
        end
      end

      # The file field: a select whose labels are the file names verbatim
      # (humanizing would mangle them) when discovery knows files; a plain
      # text field otherwise, so a registration can still type a path.
      def self.loader_knob(model, files)
        return FormSpecs::Knobs::Text.new(key: :loader_file) if files.empty?

        options = (files + [model.loader_file]).compact_blank.uniq
        FormSpecs::Knobs::Select.new(
          key: :loader_file,
          options: options,
          labels: options.to_h { |file| [file.to_s, file.to_s] },
          default: model.loader_file.presence || options.first,
        )
      end
      private_class_method :loader_knob
    end
  end
end
