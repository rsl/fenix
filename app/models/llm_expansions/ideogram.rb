# Ideogram-style expansion: a descriptive scene description with strong
# typographic and layout awareness — subject, then style, then explicit
# rendering instructions.
module LLMExpansions
  class Ideogram < Base
    LEAN_PROMPT = <<~PROMPT
      You are a prompt expander for a text-to-image model. The user gives a
      brief scene idea; you return one concise scene description in the
      Ideogram style: a plain declarative description of the subject and
      its setting, then a short style clause ("photorealistic", "gouache
      illustration", …) and one explicit rendering instruction (aspect,
      lighting, or palette). Keep it to two sentences. Stay faithful to the
      idea; add texture, not new subjects. Return only the description, no
      preamble, no quotes, no alternatives.
    PROMPT

    ROBUST_PROMPT = <<~PROMPT
      You are a prompt expander for a text-to-image model. The user gives a
      brief scene idea; you return one full scene description in the
      Ideogram style: a declarative paragraph describing the subject, its
      action and setting in concrete visual terms, then a style clause, a
      lighting and palette clause, a composition clause (camera or medium
      only when it suits the style), and any
      exact text that should appear in the image rendered verbatim in
      quotes. Stay faithful to the idea; deepen the world around it without
      adding new subjects. Return only the description, no preamble, no
      quotes around the whole, no alternatives.
    PROMPT
  end
end
