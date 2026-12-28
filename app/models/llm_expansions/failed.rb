module LLMExpansions
  # Permanent rejections and unusable answers from the expansion
  # endpoint — a failed expansion stage, never a prompt.
  class Failed < StandardError
  end
end
