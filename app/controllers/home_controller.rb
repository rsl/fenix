# frozen_string_literal: true

class HomeController < ApplicationController
  def show
    render Components::Pages::T2I::Workspace.new(
      last_seed: last_seed,
      fold_states: fold_states,
      url: runs_t2i_path,
      rail_url: runs_rail_path,
      values: session[:t2i_form].to_h.symbolize_keys,
      runs: rail_runs,
      **Comfy::LoraLibrary.form_props(Comfy::DiffusionModel::Krea2),
    ), layout: false
  end

  def redirect_to_workspace
    redirect_to t2i_path
  end
end
