# frozen_string_literal: true

class HomeController < ApplicationController
  def show
    render Components::Pages::Home.new(
      last_seed: last_seed,
      fold_states: fold_states,
      url: runs_t2i_path,
      values: session[:t2i_form].to_h.symbolize_keys,
      **Comfy::LoraLibrary.form_props(Comfy::DiffusionModel::Krea2),
    ), layout: false
  end
end
