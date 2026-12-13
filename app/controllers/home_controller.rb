# frozen_string_literal: true

class HomeController < ApplicationController
  def show
    render Views::Hello.new, layout: false
  end
end
