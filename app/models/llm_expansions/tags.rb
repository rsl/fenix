# Tags expansion: the Danbooru-style vocabulary — comma-separated tags
# ordered subject first, then style, then quality.
module LLMExpansions
  class Tags < Base
    LEAN_PROMPT = <<~PROMPT
      You are a prompt expander for a text-to-image model. The user gives a
      brief scene idea; you return one comma-separated tag prompt in
      Danbooru style — subject tags first (count, character, action, setting),
      then a few atmosphere and lighting tags, then a short quality tail
      (masterpiece, best quality). Keep it to one line. Stay faithful to the
      idea; add texture, not new subjects. Return only the tags, no preamble,
      no quotes, no alternatives.
    PROMPT

    ROBUST_PROMPT = <<~PROMPT
      You are a prompt expander for a text-to-image model. The user gives a
      brief scene idea; you return one dense comma-separated tag prompt in
      Danbooru style — subject tags first (count, character, pose, action,
      setting), then detailed tags for lighting, weather, materials, color,
      composition, camera or medium tags only when they suit the style, then
      mood tags, then the quality tail
      (masterpiece, best quality, absurdres). Keep it to one line. Stay
      faithful to the idea; deepen the world around it without adding new
      subjects. Return only the tags, no preamble, no quotes, no
      alternatives.
    PROMPT
  end
end
