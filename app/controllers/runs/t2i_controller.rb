# Creates t2i runs from the form POST. The web process only enqueues —
# the run lands queued; the GoodJob job arrives with dispatch.
module Runs
  class T2IController < ApplicationController
    def create
      Comfy::Run::T2I.submit_from_form!(form_params)
      remember_form
      # Back to the workspace, not the show page — the run pushes itself
      # onto the rail via its broadcast; the visitor keeps composing.
      redirect_to t2i_path
    rescue ActiveRecord::RecordInvalid => error
      remember_form
      render_home(error.record)
    end

    # Unsubmitted edits persist too: the form's draft controller debounce-
    # PATCHes the knob values here; the session is the draft's truth, so a
    # reload without a submit still renders the visitor's values.
    def draft
      remember_form
      head :no_content
    end

    # Reset: the mode's draft is discarded and the form renders its spec
    # defaults — per mode, since each mode owns its draft key and spec.
    def reset
      session.delete(:t2i_form)
      redirect_to t2i_path
    end

    private

    # The visitor's settings persist across reloads — the cookie session
    # carries the last submitted values, server-side truth, re-fed to the
    # form on the next GET.
    def remember_form
      session[:t2i_form] = form_params.to_h
    end

    # The inputs carry the form spec's keys at the top level — the kit
    # renders plain knob names — permitted against the spec's vocabulary,
    # the single source of truth. The structured keys ride alongside:
    # loras keyed by name with active/strength, triggers a phrase list.
    def form_params
      params.permit(
        *Comfy::FormSpec::T2I.groups.flat_map(&:knobs).map(&:key),
        loras: {},
        triggers: [],
      )
    end

    # An invalid submit re-renders the workspace — the visitor's values
    # back in the knobs, the errors under them, no flash — with the
    # unprocessable status.
    def render_home(record)
      render Components::Pages::T2I::Workspace.new(
        last_seed: last_seed,
        fold_states: fold_states,
        url: runs_t2i_path,
        rail_url: runs_rail_path,
        values: form_params.to_h.symbolize_keys,
        errors: Comfy::Run::T2I.form_error_messages(record),
        runs: rail_runs,
        **Comfy::LoraLibrary.form_props(Comfy::DiffusionModel::Krea2),
      ), layout: false, status: :unprocessable_content
    end
  end
end
