# Creates t2i runs from the form POST. The web process only enqueues —
# the run lands queued; the GoodJob job arrives with dispatch.
module Runs
  class T2IController < ApplicationController
    def create
      run = Comfy::Run::T2I.submit_from_form!(form_params)
      redirect_to run_path(run)
    rescue ActiveRecord::RecordInvalid => error
      render_home(error.record)
    end

    private

    # The inputs carry the form spec's keys at the top level — the kit
    # renders plain knob names — permitted against the spec's vocabulary,
    # the single source of truth.
    def form_params
      params.permit(*Comfy::FormSpec::T2I.groups.flat_map(&:knobs).map(&:key))
    end

    # An invalid submit re-renders the home page — the visitor's values
    # back in the knobs, the errors under them, no flash — with the
    # unprocessable status.
    def render_home(record)
      render Components::Pages::Home.new(
        last_seed: last_seed,
        fold_states: fold_states,
        url: runs_t2i_path,
        values: form_params.to_h.symbolize_keys,
        errors: Comfy::Run::T2I.form_error_messages(record),
      ), layout: false, status: :unprocessable_content
    end
  end
end
