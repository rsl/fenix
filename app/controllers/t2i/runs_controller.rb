# frozen_string_literal: true

module T2I
  # The t2i run surface: the mode's verbs and its workspace assembly, one
  # controller owning everything under /t2i/runs. The web process only
  # enqueues — the run lands queued; the GoodJob job arrives with dispatch.
  class RunsController < RunsController
    # The compose view — the mode's own address, /t2i.
    def new
      workspace
    end

    def create
      Comfy::Run::T2I.submit_from_form!(form_params)
      remember_form
      # Back to the compose view, not the run view — the run pushes itself
      # onto the rail via its broadcast; the visitor keeps composing.
      redirect_to t2i_path
    rescue ActiveRecord::RecordInvalid => error
      remember_form
      workspace(errors: Comfy::Run::T2I.form_error_messages(error.record), status: :unprocessable_content)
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

    # The t2i workspace assembly — every t2i page renders through this one
    # builder. The compose view and the run view read the session draft;
    # the bounce re-renders the just-posted values (remember_form has
    # stored them by then, so the session is current either way). The run
    # view's dialog opens from the address itself — lightbox_controller.js
    # reads the path on connect.
    def workspace(errors: nil, status: :ok)
      render Components::Pages::T2I::Workspace.new(
        last_seed: last_seed,
        fold_states: fold_states,
        url: t2i_runs_path,
        rail_url: t2i_runs_path,
        values: session[:t2i_form].to_h.symbolize_keys,
        errors: errors.to_h,
        runs: rail_runs,
        **Comfy::LoraLibrary.form_props(Comfy::DiffusionModel::Krea2),
      ), layout: false, status: status
    end
  end
end
