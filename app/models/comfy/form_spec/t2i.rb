# The t2i form spec: the idea group (idea text, expansion selects), the
# dimensions group (width/height matching the composition's knob seeds),
# and the optional seed override. Keys are form-level names that map onto
# Comfy::Run::T2I at submit: idea → base_prompt, expander/depth → columns,
# width/height → Parameters members, seed → the run's seed column.
module Comfy
  FormSpec::T2I = FormSpec.define do
    group :prompt, label: 'Idea', open: true do
      text :idea, rows: 4
      select :expander, options: %i[natural_language tags ideogram], default: :natural_language
      select :depth, options: %i[lean robust], default: :lean
    end

    group :dimensions, label: 'Dimensions' do
      number :width, bounds: 512..2048, step: 64, default: 1024
      number :height, bounds: 512..2048, step: 64, default: 1024
    end

    group :seed, label: 'Seed' do
      number :seed, bounds: 0..18_446_744_073_709_551_615, step: 1, optional: true
    end
  end
end
