# frozen_string_literal: true

class HomeController < ApplicationController
  def show
    render Components::Pages::Home.new(
      last_seed: last_seed,
      fold_states: fold_states,
      url: runs_t2i_path,
    ), layout: false
  end
end
