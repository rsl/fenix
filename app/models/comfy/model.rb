# Comfy::Model is the selectable instance of a family: file identity,
# slug, display name, piece selection, voice tweaks, and lora scope.
# Retiring tombstones with discarded_at; retired rows still resolve for
# runs and drafts, while the form offers only active rows.
module Comfy
  # :reek:MissingSafeMethod -- the tombstone write is the only retirement; no safe twin.
  class Model < ApplicationRecord
    DEFAULT_SLUG = 'krea_2'
    ROLE_ENTRIES = { load: :load_entries, sample: :sample_entries }.freeze

    belongs_to :family, class_name: 'Comfy::Family', inverse_of: :models

    validates :name, presence: true
    validates :slug, presence: true, uniqueness: true
    validates :loader_file, presence: true
    validate :piece_selection_is_known
    validate :voice_tweaks_are_valid

    scope :active, -> { where(discarded_at: nil) }

    def self.default
      resolve(DEFAULT_SLUG)
    end

    # Whether the slug names a model the form may offer or switch to —
    # retired rows stay resolvable but leave the select.
    def self.registered?(slug) = active.exists?(slug: slug.to_s)

    # Finds retired rows too: runs and drafts recorded a slug still
    # resolve after retirement.
    def self.resolve(slug)
      find_by(slug: slug.to_s) || raise(NameError, "no diffusion model #{ slug.inspect }")
    end

    def self.resolve_or_default(slug)
      find_by(slug: slug.to_s) || default
    end

    def self.select_options = active.order(:id).pluck(:slug)

    def self.labels = active.order(:id).pluck(:slug, :name).to_h

    def discard!
      update!(discarded_at: Time.current)
    end

    def discarded? = discarded_at.present?

    # The model's piece tweaks for one recipe role, keyed by entry `as`:
    # `enabled` toggles optional pieces, `values` overrides piece params.
    def piece_tweaks(role)
      (piece_selection || {}).fetch(role.to_s, {})
    end

    # The model's effective voice, param-keyed: the family's defaults
    # under the row's form-keyed voice tweaks.
    def voice_params
      family.voice_defaults.merge(family.voice_params(voice_tweaks))
    end

    private

    def piece_selection_is_known
      return unless family

      piece_selection.to_h.each do |role, tweaks|
        reader = ROLE_ENTRIES[role.to_sym]
        if reader
          check_piece_tweaks(role, tweaks, family.public_send(reader))
        else
          errors.add(:piece_selection, "unknown role #{ role.inspect }")
        end
      end
    end

    def check_piece_tweaks(role, tweaks, entries)
      names = entries.map { |entry| entry[:as].to_s }
      tweaks.to_h.each do |as, tweak|
        if names.exclude?(as.to_s)
          errors.add(:piece_selection, "#{ role }: no entry #{ as.inspect }")
        else
          check_tweak_fields(role, as, tweak)
        end
      end
    end

    def check_tweak_fields(role, name, tweak)
      extra = tweak.to_h.keys - %w[enabled values]
      errors.add(:piece_selection, "#{ role }.#{ name }: unknown tweak fields #{ extra.join(', ') }") if extra.any?
    end

    def voice_tweaks_are_valid
      return unless family

      specs = family.voice_knob_specs.index_by(&:key)
      voice_tweaks.to_h.each { |key, value| validate_voice_tweak(specs, key, value) }
    rescue ArgumentError, KeyError => error
      errors.add(:voice_tweaks, error.message)
    end

    def validate_voice_tweak(specs, key, value)
      knob = specs[key.to_sym]
      error = knob ? knob.validation_error(value) : 'is not a voice knob of the family'
      errors.add(:voice_tweaks, "#{ key }: #{ error }") if error
    end
  end
end
