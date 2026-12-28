# frozen_string_literal: true

# The diffusion-family catalog: every family row with its recipe, voice
# knobs, and models. Editing is the wizard's minimal surface — the name.
class FamiliesController < ApplicationController
  def index
    render Components::Pages::Families::Index.new(
      rows: family_rows,
    ), layout: false
  end

  def show
    family = find_family
    render Components::Pages::Families::Show.new(
      family: family,
      edit_url: edit_family_path(family),
      models: model_rows(family),
    ), layout: false
  end

  def edit
    family = find_family
    render_edit(family)
  end

  def update
    family = find_family
    if family.update(family_params)
      redirect_to family_path(family)
    else
      render_edit(family, errors: errors_for(family), status: :unprocessable_content)
    end
  end

  private

  def find_family
    Comfy::Family.find(params.expect(:id))
  end

  def family_params
    params.permit(:name)
  end

  def render_edit(family, errors: {}, status: :ok)
    render Components::Pages::Families::Edit.new(
      family: family,
      show_url: family_path(family),
      spec: Comfy::FormSpecs::Family.build,
      values: { name: family.name },
      url: family_path(family),
      errors: errors,
    ), layout: false, status: status
  end

  def family_rows
    Comfy::Family.order(:id).includes(:models).map do |family|
      {
        name: family.name,
        models_count: family.models.size,
        status: family.discarded? ? 'retired' : 'active',
        href: family_path(family),
      }
    end
  end

  def model_rows(family)
    family.models.order(:id).map do |model|
      {
        name: model.name,
        slug: model.slug,
        loader_file: model.loader_file,
        status: model.discarded? ? 'retired' : 'active',
        href: edit_model_path(model),
      }
    end
  end

  def errors_for(record)
    record.errors.to_hash.transform_values(&:first)
  end
end
