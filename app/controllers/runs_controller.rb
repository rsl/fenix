# The mode-agnostic run surface: the record knows its own type; the page
# renders from its state.
class RunsController < ApplicationController
  def show
    run = Comfy::Run.find(params.expect(:id))
    render Components::Pages::Runs::Show.new(run: run), layout: false
  end
end
