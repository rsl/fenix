# The mode-agnostic run surface: the record knows its own type; the page
# renders from its state.
class RunsController < ApplicationController
  def show
    run = Comfy::Run.find(params.expect(:id))
    render Components::Pages::Runs::Show.new(run: run), layout: false
  end

  # The rail frame's reload target: the kit rail re-rendered from the
  # records — the truth the live path keeps reloading. url: nil — the
  # response frame must not re-declare src (see RunRail). Runs come from
  # the shared rail_runs on ApplicationController.
  def rail
    render Components::Kit::RunRail.new(entries: Components::Pages::RunRailEntries.for(rail_runs)), layout: false
  end

  # The lightbox fragment: viewer pane + facts sidebar for one run, filled
  # into the workspace's dialog on open. Read straight off the record.
  def lightbox
    render Components::Pages::Runs::Lightbox.new(run: Comfy::Run.find(params.expect(:id))), layout: false
  end
end
