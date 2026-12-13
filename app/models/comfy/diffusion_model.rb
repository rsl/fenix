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

    # The library folder root this model's LoRAs live under — the picker
    # filters the box's Lora Manager listing to it. Unset means the model
    # takes no user LoRAs (no root the picker could browse).
    def self.lora_folder_root(root=nil)
      root ? @lora_folder_root = root : @lora_folder_root
    end

    def self.loader_component = @loader
    def self.preset_values = @preset || {}

    # The form vocabulary → class mapping, explicit on purpose — deriving
    # the constant by camelizing the name is string surgery that crashes
    # at dispatch on any mismatch. Referencing Krea2 here autoloads its
    # file, which calls the DSL above — so this line sits at the BOTTOM
    # of the class body, after the DSL is defined.
    # The keys are the form vocabulary as stored — strings, not symbols.
    # rubocop:disable-next Style/StringHashKeys -- the form vocabulary is string-native.
    # rubocop:disable-next Layout/ClassStructure -- the bottom placement is
    # functional: the constant's autoload must see the DSL already defined.
    REGISTRY = { 'krea_2' => Krea2 }.freeze

    def self.resolve(name)
      REGISTRY.fetch(name) { raise NameError, "no diffusion model #{ name.inspect }" }
    end
  end
end
