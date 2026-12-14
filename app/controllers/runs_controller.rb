# frozen_string_literal: true

# The run-surface base: the reading verbs every mode's run collection
# shares, written once — the mode's controller supplies only its
# workspace assembly. show is the run view's address: html renders the
# mode's workspace (the lightbox opens from the address itself, via
# lightbox_controller.js), and the :lightbox format is the walking
# embed fragment the dialog fetches.
class RunsController < ApplicationController
  # The collection — the rail frame's reload target: the kit rail
  # re-rendered from the records — the truth the live path keeps
  # reloading. url: nil — the response frame must not re-declare src
  # (see RunRail).
  def index
    render Components::Kit::RunRail.new(entries: Components::Pages::RunRailEntries.for(rail_runs)), layout: false
  end

  def show
    run = Comfy::Run.find(params.expect(:id))
    respond_to do |format|
      format.html { workspace }
      format.lightbox { render Components::Pages::Runs::Lightbox.new(run: run), layout: false }
    end
  end

  private

  # The mode's workspace assembly — the one builder its surface renders
  # through: the compose view (new), the invalid-submit bounce (errors),
  # and the run view's html format all land here. Each mode overrides;
  # the base refuses, so a mode that forgot fails loudly.
  def workspace(...)
    raise NotImplementedError, "#{ self.class } must assemble its mode's workspace"
  end
end
