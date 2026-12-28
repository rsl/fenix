# frozen_string_literal: true

# The diffusion-model catalog and its wizard: registered rows (active and
# retired tombstones) beside the box's scanned unregistered files;
# register from a scanned file, edit the row's fields, retire as a
# tombstone, scan to refresh the discovery cache.
class ModelsController < ApplicationController
  def index
    render_index(values: register_values)
  end

  def edit
    model = find_model
    render_edit(model)
  end

  def create
    model = Comfy::Model.new(model_params)
    if model.save
      redirect_to edit_model_path(model)
    else
      render_index(
        errors: errors_for(model),
        values: model_params.to_h.symbolize_keys,
        status: :unprocessable_content,
      )
    end
  end

  def update
    model = find_model
    if model.update(model_params)
      redirect_to models_path
    else
      render_edit(model, errors: errors_for(model), status: :unprocessable_content)
    end
  end

  def retire
    find_model.discard!
    redirect_to models_path
  end

  def scan
    Comfy::ModelDiscovery.refresh!
    redirect_to models_path
  end

  private

  def find_model
    Comfy::Model.find(params.expect(:id))
  end

  def model_params
    params.permit(:name, :slug, :family_id, :loader_file, :lora_folder_root, :lora_training_marker)
  end

  def render_index(values:, errors: {}, status: :ok)
    render Components::Pages::Models::Index.new(
      models: model_rows,
      scanned: scanned_rows,
      spec: register_spec,
      values: values,
      url: models_path,
      errors: errors,
      scan_url: scan_models_path,
      scan_spec: action_spec,
    ), layout: false, status: status
  end

  def render_edit(model, errors: {}, status: :ok)
    render Components::Pages::Models::Edit.new(
      model: model,
      index_url: models_path,
      spec: edit_spec(model),
      values: edit_values(model),
      url: model_path(model),
      errors: errors,
      retire_url: retire_model_path(model),
      retire_spec: action_spec,
    ), layout: false, status: status
  end

  # The one-button forms (scan, retire) render through the kit Form with an
  # empty spec — no knobs, just the token and the submit.
  def action_spec
    Comfy::FormSpec.define
  end

  def model_rows
    Comfy::Model.includes(:family).order(:id).map do |model|
      {
        name: model.name,
        slug: model.slug,
        family: model.family.name,
        loader_file: model.loader_file,
        status: model.discarded? ? 'retired' : 'active',
        href: edit_model_path(model),
      }
    end
  end

  # Each scanned file links back to the index with the register form
  # prefilled for its family and file.
  def scanned_rows
    scanned_entries.map do |entry|
      {
        family: entry[:family].name,
        file: entry[:file],
        href: models_path(family_id: entry[:family].id, loader_file: entry[:file]),
      }
    end
  end

  def families
    @families ||= Comfy::Family.where(discarded_at: nil).order(:id)
  end

  def scanned_entries
    @scanned_entries ||= Comfy::ModelDiscovery.unregistered
  end

  def scanned_files
    scanned_entries.pluck(:file).uniq
  end

  def register_spec
    Comfy::FormSpecs::Model.build(Comfy::Model.new, families: families.to_a, files: scanned_files)
  end

  # The register form's opening values: a scanned row's link prefills the
  # family and file; otherwise the first family and first scanned file.
  def register_values
    {
      name: '',
      slug: '',
      family_id: params[:family_id].presence || families.first&.id,
      loader_file: params[:loader_file].presence || scanned_files.first,
      lora_folder_root: '',
      lora_training_marker: '',
    }
  end

  def edit_spec(model)
    Comfy::FormSpecs::Model.build(
      model,
      families: edit_families(model),
      files: Comfy::ModelDiscovery.files_for(model.family),
    )
  end

  def edit_families(model)
    active = families.to_a
    active << model.family if active.exclude?(model.family)
    active
  end

  def edit_values(model)
    {
      name: model.name,
      slug: model.slug,
      family_id: model.family_id,
      loader_file: model.loader_file,
      lora_folder_root: model.lora_folder_root,
      lora_training_marker: model.lora_training_marker,
    }
  end

  def errors_for(record)
    record.errors.to_hash.transform_values(&:first)
  end
end
