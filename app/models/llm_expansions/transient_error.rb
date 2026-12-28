module LLMExpansions
  # Retryable endpoint failures (network, timeout, 429/5xx, non-JSON) —
  # the retry loop tries twice, then the run fails.
  class TransientError < StandardError
  end
end
