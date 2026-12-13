# The t2i form spec: the idea group (idea text, expansion selects), the
# dimensions group (aspect ratio + resolution budget — the pixel-budget
# model, width/height derive at submit), and the optional seed override.
# Keys are form-level names that map onto Comfy::Run::T2I at submit:
# idea → base_prompt, expander/depth → columns, aspect/resolution →
# derived width/height Parameters members, seed → the run's seed column.
module Comfy
  FormSpec::T2I = FormSpec.define do
    group :prompt, label: 'Idea', open: true do
      text :idea, rows: 4
      select :expander, options: %i[natural_language tags ideogram], default: :natural_language, half: true
      select :depth, options: %i[lean robust], default: :lean, half: true
    end

    group :dimensions, label: 'Dimensions' do
      select :aspect, options: %w[1:1 5:4 4:5 3:2 2:3 16:9 9:16 21:9 9:21 4:3 3:4], default: '4:5', half: true
      select :resolution, options: [1024, 1280, 1536, 2048], default: 2048, half: true
    end

    group :seed, label: 'Seed' do
      seed :seed
    end
  end
end
