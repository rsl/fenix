# Comfy::Family is the architecture row: an ordered recipe of code pieces
# per role (load, sample) plus the voice knob declarations the form layer
# renders and the Linker values. Retiring tombstones with discarded_at;
# rows are never destroyed.
module Comfy
  # :reek:MissingSafeMethod -- the tombstone write is the only retirement; no safe twin.
  class Family < ApplicationRecord
    KNOB_FIELDS = {
      number: %i[default min max step optional half],
      select: %i[default options labels optional half],
      toggle: %i[default optional half],
      text: %i[rows optional half],
      seed: [],
    }.freeze

    has_many :models, class_name: 'Comfy::Model', inverse_of: :family

    validates :name, presence: true
    validate :recipe_is_valid
    validate :voice_knobs_are_valid

    def discard!
      update!(discarded_at: Time.current)
    end

    def discarded?
      discarded_at.present?
    end

    # Recipe entries for one role, as Metacomponent.build takes them.
    def entries(role)
      recipe_entries(role.to_s)
    end

    def load_entries = entries(:load)

    def sample_entries = entries(:sample)

    # The load-role piece whose file param the model row's loader_file
    # fills and whose /object_info input list discovery scans.
    def base_loader_piece
      load_entries.map { |entry| Comfy::Piece.resolve(entry[:piece]) }.detect(&:file_param) ||
        raise(ArgumentError, "#{ name } declares no load piece with a file param")
    end

    # The /object_info list discovery reads: the base loader piece's node
    # class_type and the input name its file list lives under.
    def discovery_inputs
      piece = base_loader_piece
      input = piece.discovery_input
      raise(ArgumentError, "#{ name } base loader piece declares no discovery input") unless input

      { class_type: piece.nodes.values.first[:binding].class_type, input: input.to_s }
    end

    def voice_knob_specs
      Array(voice_knobs).map { |declaration| build_voice_knob(declaration) }
    end

    # Param-name keyed defaults the Linker resolves voice placeholders from.
    def voice_defaults
      Array(voice_knobs).each_with_object({}) do |declaration, defaults|
        next unless declaration.key?('default')

        defaults[voice_param(declaration)] = declaration['default']
      end
    end

    # Form key → placeholder param name for the family's voice knobs
    # (sampler → sampler_name where they differ).
    def voice_param_map
      Array(voice_knobs).to_h { |declaration| [declaration['key'].to_sym, voice_param(declaration)] }
    end

    # Form-keyed voice values (what the form collects and the model row
    # tweaks) mapped onto placeholder param names.
    def voice_params(values)
      supplied = values.to_h { |key, value| [key.to_sym, value] }
      voice_param_map.each_with_object({}) do |(key, param), params|
        params[param] = supplied[key] if supplied.key?(key)
      end
    end

    # Voice knob keys whose param no recipe piece references — the form
    # hides them rather than post a value nothing reads.
    def unreferenced_voice_keys
      referenced = referenced_params
      Array(voice_knobs).reject { |declaration| referenced.include?(voice_param(declaration)) }
        .map { |declaration| declaration['key'].to_sym }
    end

    private

    def recipe_entries(role)
      (recipe || {}).fetch(role, []).map do |entry|
        { piece: entry['piece'], as: entry['as'].to_sym, values: entry['values'] || {} }
      end
    end

    def referenced_params
      %w[load sample].flat_map { |role| recipe_entries(role) }
        .flat_map { |entry| piece_fields(entry[:piece]) }
        .filter_map { |value| value[Comfy::Metacomponent::PARAM_PLACEHOLDER, 1] if value.is_a?(String) }
        .map(&:to_sym)
    end

    def piece_fields(piece_key)
      Comfy::Piece.resolve(piece_key).nodes.values.flat_map { |node| node[:fields].values }
    end

    def recipe_is_valid
      unknown_roles = (recipe || {}).keys - %w[load sample]
      errors.add(:recipe, "unknown roles: #{ unknown_roles.join(', ') }") if unknown_roles.any?

      %w[load sample].each { |role| validate_recipe_role(role, (recipe || {}).fetch(role, [])) }
    end

    def validate_recipe_role(role, entries)
      repeats = repeated_names(entries)
      unknown = unknown_pieces(entries)
      errors.add(:recipe, "#{ role } repeats as: #{ repeats.join(', ') }") if repeats.any?
      errors.add(:recipe, "#{ role } names unknown pieces: #{ unknown.join(', ') }") if unknown.any?
    end

    def repeated_names(entries)
      entries.map { |entry| entry['as'].to_s }.tally.select { |_as, count| count > 1 }.keys
    end

    def unknown_pieces(entries)
      entries.map { |entry| entry['piece'] }.reject { |key| Comfy::Piece.keys.include?(key.to_s) }
    end

    def voice_knobs_are_valid
      duplicates = Array(voice_knobs).map { |declaration| declaration['key'] }
        .tally.select { |_key, count| count > 1 }.keys
      errors.add(:voice_knobs, "duplicate knob keys: #{ duplicates.join(', ') }") if duplicates.any?

      voice_knob_specs
    rescue ArgumentError, KeyError => error
      errors.add(:voice_knobs, error.message)
    end

    def build_voice_knob(declaration)
      kind = declaration.fetch('kind').to_sym
      fields = KNOB_FIELDS.fetch(kind) { raise ArgumentError, "unknown voice knob kind #{ kind.inspect }" }
      check_knob_fields(declaration, fields)
      FormSpecs::Knob.registry.fetch(kind).new(
        key: declaration.fetch('key').to_sym,
        **knob_attributes(declaration, fields),
      )
    end

    def check_knob_fields(declaration, fields)
      extra = declaration.keys - fields.map(&:to_s) - %w[key kind param]
      return if extra.none?

      raise(ArgumentError, "voice knob #{ declaration['key'].inspect } has unknown fields: #{ extra.join(', ') }")
    end

    def knob_attributes(declaration, fields)
      attributes = declaration.slice(*fields.map(&:to_s)).symbolize_keys
      attributes[:bounds] = attributes.delete(:min)..attributes.delete(:max) if attributes.key?(:min)
      attributes
    end

    def voice_param(declaration)
      (declaration['param'] || declaration['key']).to_sym
    end
  end
end
