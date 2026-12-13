# Comfy::DiffusionModel is a file-backed model definition: which loader
# component fills a composition's load role, and the preset that values
# the generic stage's params (shift, cfg, steps, sampler, scheduler).
# Model differences are sibling classes, never variants.
module Comfy
  # Subclasses declare via these class methods, so it must stay a class
  # rather than the module StaticClass prefers.
  # rubocop:disable-next Style/StaticClass
  class DiffusionModel
    def self.loader(component_class)
      @loader = component_class
    end

    def self.preset(values)
      @preset = values
    end

    def self.loader_component = @loader
    def self.preset_values = @preset || {}
  end
end
