# Prompt expansion: a namespace of full model-style classes, one per
# expansion strategy, each owning its two prompt constants (lean and
# robust). call! is the pipeline seam — it resolves the run's expander
# class and depth, calls the batch LLM endpoint, validates the response
# as untrusted input, and stores the expanded prompt on the record.
# Failure law: a dead endpoint fails in seconds (tight timeouts),
# transient errors retry twice with short backoff, permanent ones fail
# immediately — and the run fails visibly with the reason. No verbatim
# fallback, no silent degradation: an unusable response is a failed
# expansion stage, never a prompt.
module LLMExpansions
  # The keys are the expander_class column values as stored — strings,
  # not symbols.
  CLASSES = {
    # rubocop:disable-next Style/StringHashKeys -- the expander vocabulary is string-native.
    'natural_language' => 'LLMExpansions::NaturalLanguage',
    # rubocop:disable-next Style/StringHashKeys -- the expander vocabulary is string-native.
    'tags' => 'LLMExpansions::Tags',
    # rubocop:disable-next Style/StringHashKeys -- the expander vocabulary is string-native.
    'ideogram' => 'LLMExpansions::Ideogram',
  }.freeze

  MAX_PROMPT_LENGTH = 4000
  RETRY_BACKOFF = 2
  TRANSIENT_STATUSES = [429, 500, 502, 503, 504].freeze

  # The depth picks the class's prompt constant; the run's idea is the
  # user content and the active LoRA trigger phrases ride the system
  # prompt as a style hint. The expanded prompt lands on the record — the
  # idea and the expansion are stored separately, always.
  def self.call!(run)
    class_name = CLASSES.fetch(run.expander_class) do
      raise Failed, "unknown expander class #{ run.expander_class.inspect }"
    end
    text = class_name.constantize.expand(
      run.base_prompt, depth: run.expander_depth, trigger_phrases: run.params.triggers,
    )
    run.update!(expanded_prompt: text)
  end
end
