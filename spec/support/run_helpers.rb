# frozen_string_literal: true

require 'base64'

# Run creation for the specs: one queued t2i run over the default params
# bag, a submitted run, the full form vocabulary the form specs drive,
# and the final-image attachment the lightbox specs show.
module RunHelpers
  # A 1×1 transparent PNG — enough bytes for Active Storage to call it an
  # image; the specs test our wiring, not image decoding.
  PNG_BYTES = Base64.decode64(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  ).freeze

  # The full form vocabulary — every form key posted with its default
  # value, so an example overrides only the keys it tests.
  FORM_VOCABULARY = {
    model: 'krea_2',
    idea: 'a lighthouse in fog',
    expander: 'none',
    depth: 'lean',
    aspect: '4:5',
    resolution: '2048',
    seed: '',
    steps: '20',
    sampler: 'euler_ancestral',
    scheduler: 'radiance_shift',
    shift: '0.9',
    cfg: '1',
  }.freeze

  # A queued t2i run over the default params — the base record every
  # spec that needs one starts from.
  def create_run(base_prompt: 'a lighthouse in fog', **attributes)
    Comfy::Runs::T2I.create!(
      base_prompt: base_prompt,
      params: Comfy::Runs::T2I::ParametersCoder.default,
      **attributes,
    )
  end

  # A submitted run through the submit seam.
  def submit_run(idea: 'a lighthouse in fog', **attributes)
    Comfy::Runs::T2I.submit!(idea: idea, **attributes)
  end

  # A form submit carrying the full vocabulary, overridable per example.
  def submit_form_run(**overrides)
    Comfy::Runs::T2I.submit_from_form!(**FORM_VOCABULARY, **overrides)
  end

  # A final output row carrying the minimal image.
  def attach_output_image(run, node_id: 'save.save')
    run.outputs.create!(node_id: node_id, variant: 'final')
      .image.attach(io: StringIO.new(PNG_BYTES), filename: 'out.png', content_type: 'image/png')
  end
end
