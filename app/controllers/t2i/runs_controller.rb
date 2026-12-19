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
    # PATCHes the knob values here; the draft row is the truth, so a
    # reload without a submit still renders the visitor's values.
    def draft
      remember_form
      head :no_content
    end

    # Reset: the mode's draft is discarded and the form renders its spec
    # defaults — per mode, since each mode owns its draft key and spec.
    def reset
      T2I::Draft.find_by(token: session[:t2i_draft_token])&.update!(form_values: {})
      redirect_to t2i_path
    end

    # Resume: the manual unpause the breaker law demands — untrips every
    # endpoint and sends the parked runs back to queued in original order.
    def resume
      Pipeline::Breakers.resume!
      redirect_to t2i_path
    end

    private

    # The visitor's settings persist across reloads — a draft row keyed by
    # the session's token carries the last submitted values, re-fed to the
    # form on the next GET. The token is the only draft fact in the cookie
    # session, so a long idea can never overflow the 4KB cap.
    def remember_form
      draft = T2I::Draft.find_or_initialize_by(token: draft_token)
      draft.update!(form_values: form_params.to_h)
    end

    # The draft's values for this session; a fresh visitor has no token
    # yet, so the draft reads as empty.
    def draft_values
      T2I::Draft.find_by(token: draft_token)&.form_values.to_h
    end

    def draft_token
      session[:t2i_draft_token] ||= SecureRandom.uuid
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
    # builder. The compose view and the run view read the session's draft;
    # the bounce re-renders the just-posted values (remember_form has
    # stored them by then, so the draft is current either way). The run
    # view's dialog opens from the address itself — lightbox_controller.js
    # reads the path on connect.
    def workspace(errors: nil, status: :ok)
      render Components::Pages::T2I::Workspace.new(
        last_seed: last_seed,
        fold_states: fold_states,
        url: t2i_runs_path,
        rail_url: t2i_runs_path,
        values: draft_values.symbolize_keys,
        errors: errors.to_h,
        runs: rail_runs,
        **Comfy::LoraLibrary.form_props(Comfy::DiffusionModel::Krea2),
      ), layout: false, status: status
    end
  end
end
