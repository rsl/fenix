# Comfy::DiffusionModel is a file-backed model definition: which loader
# component fills a composition's load role, and the preset that values
# the generic stage's params (shift, cfg, steps, sampler, scheduler).
# Model differences are sibling classes, never variants.
module Comfy
  # Subclasses declare via these class methods, so it must stay a class
  # rather than the module StaticClass prefers.
  # rubocop:disable-next Style/StaticClass
  class DiffusionModel
    # The form vocabulary → class mapping, explicit on purpose — deriving
    # the constant by camelizing the name is string surgery that crashes
    # at dispatch on any mismatch. The lambdas resolve lazily: each model
    # file calls the DSL methods below at load time, so the constants can't
    # be referenced eagerly before the DSL exists.
    # The keys are the form vocabulary as stored — strings, not symbols.
    # rubocop:disable-next Style/StringHashKeys -- the form vocabulary is string-native.
    REGISTRY = {
      'krea_2' => -> { Krea2 },
      'kage_illustrious_x' => -> { KageIllustriousX },
      'homo_fidelis_anima' => -> { HomoFidelisAnima },
      'homosimile_anima' => -> { HomoSimileAnima },
      'homosimile_ilxl' => -> { HomoSimileIlxl },
      'homosimile_naixl' => -> { HomoSimileNaixl },
      'arthemy_western_art' => -> { ArthemyWesternArt },
      'rustorious_il6' => -> { RustoriousIl6 },
    }.freeze

    # The default model: the form's resting choice and the fallback for an
    # absent or unknown name.
    DEFAULT = 'krea_2'

    # The stock sampling voice for checkpoint-family (SDXL-line) models —
    # where real runs start; a model refined after real runs declares its
    # own preset on top of the checkpoint declaration.
    CHECKPOINT_VOICE = {
      shift: 1.0,
      cfg: 5.0,
      steps: 28,
      sampler_name: 'dpmpp_2m',
      scheduler_name: 'karras',
    }.freeze

    def self.loader(component_class)
      @loader = component_class
    end

    def self.preset(values)
      @preset = values
    end

    # The model's display label — the form select and the read-side facts
    # show this; declared on each sibling, never inferred from the key.
    def self.label(text=nil)
      text ? @label = text : @label
    end

    # A checkpoint-family model: the shared Checkpoint loader fills the
    # load role, the file rides as the preset's checkpoint_name param, and
    # the stock sampling voice is the preset. A model diverging from the
    # voice declares its own preset after this.
    def self.checkpoint(file)
      loader Comfy::Component::Loaders::Checkpoint
      preset({ checkpoint_name: file }.merge(CHECKPOINT_VOICE))
    end

    # The library folder root this model's LoRAs live under — the picker
    # filters the box's Lora Manager listing to it. Unset means the model
    # takes no user LoRAs (no root the picker could browse).
    def self.lora_folder_root(root=nil)
      root ? @lora_folder_root = root : @lora_folder_root
    end

    # The training-run filename marker this model's self-trained LoRAs
    # carry — stripped from the derived display name, and a declared
    # civitai name echoing it falls back to the derived name. Unset means
    # no marker to strip.
    def self.lora_training_marker(marker=nil)
      marker ? @lora_training_marker = marker : @lora_training_marker
    end

    def self.loader_component = @loader
    def self.preset_values = @preset || {}

    # The form vocabulary's display labels, derived from the registry —
    # one source for the model select's labels map.
    def self.labels
      REGISTRY.transform_values { |resolver| resolver.call.label }
    end

    def self.registered?(name) = REGISTRY.key?(name.to_s)

    def self.resolve(name)
      REGISTRY.fetch(name) { raise NameError, "no diffusion model #{ name.inspect }" }.call
    end

    # The model a name resolves to — the default model when the name is
    # absent or unknown (a fresh draft, a tampered request).
    def self.resolve_or_default(name)
      resolve(registered?(name) ? name.to_s : DEFAULT)
    end
  end
end
