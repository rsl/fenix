# The run's dispatch job: claim the box, dispatch the graph, await the
# render — the whole lifecycle walk happens here, on the runs queue in
# the dedicated jobs process. The web process only enqueues. Retry-on-
# running: a Held claim re-raises for GoodJob's retry, FIFO resumes.
module Comfy
  # :reek:RepeatedConditional -- the failure sites case on the error class
  # by design: parking, strike accounting, and message shaping are three
  # rules over one exception; polymorphic error objects would buy nothing
  # at two endpoints.
  # :reek:TooManyStatements -- perform's walk is the dispatch contract:
  # gate, dispatch, release, and the three failure exits are one ritual.
  class RunJob < ApplicationJob
    queue_as :runs

    PROMPT_TIMEOUT = 30.minutes
    POLL_INTERVAL = 2

    STRANDED_CLAIM = 'the job died between claim and submit — nothing was dispatched'

    retry_on Comfy::Gates::Held, wait: 5.seconds, attempts: 360

    # A paused run is waiting for manual resume — its job exits without
    # dispatch; resume re-queues it and a fresh job claims. A rendering
    # run arriving here is a job killed mid-poll (worker restart): the
    # poll resumes below instead of stranding the run on the gate.
    def perform(run)
      return resume_run(run) if resumable?(run)

      claim_and_dispatch(run) if dispatchable?(run)
    rescue Pipelines::Breakers::Tripped => error
      park_or_fail(run, error)
    rescue StandardError => error
      # Crashes before dispatch (breaker check, gate claim) must not strand
      # a queued run as a silently discarded job. Held re-raises — the
      # retry law lives outside this net.
      raise if error.is_a?(Comfy::Gates::Held)

      settle_crash(run, error)
    end

    def resume_run(run)
      return resume_rendering(run) if run.rendering?

      resume_expanding(run)
    end

    # A crash after the dispatchable check — the run fails visibly and the
    # gate line keeps moving.
    # :reek:UtilityFunction -- stateless on purpose: the run's columns are
    # the data, the gate is the line.
    def settle_crash(run, error)
      run.fail!("dispatch crashed: #{ error.class }: #{ error.message }")
      Gates.dispatch_next
    end

    # Only a queued run dispatches — paused waits for manual resume,
    # discarded is gone, everything else is already claimed or settled.
    # :reek:UtilityFunction -- stateless on purpose; the job is the caller,
    # the run's columns are the data.
    def dispatchable?(run)
      !run.discarded? && run.status == 'queued'
    end

    # A live run (rendering or expanding) belongs to the job that
    # claimed it. Another job for the same run — a Held retry racing
    # dispatch_next's fresh job — must not resume it; an unowned run
    # predates the token and still resumes.
    def resumable?(run)
      (run.rendering? || run.expanding?) &&
        (run.runner_job_id.blank? || run.runner_job_id == job_id)
    end

    # The killed-mid-poll path: the box's history is the truth, so a
    # finished render settles immediately and a lost one times out
    # visibly. A rendering run with no prompt_id was claimed but never
    # submitted — nothing to await, so it fails and frees the gate.
    def resume_rendering(run)
      return fail_stranded(run) if run.prompt_id.blank?

      await_and_complete(run)
      Gates.dispatch_next
    rescue StandardError => error
      settle_failure(run, error)
      Gates.dispatch_next
    end

    private

    def fail_stranded(run)
      run.fail!(STRANDED_CLAIM)
      Gates.dispatch_next
    end

    # The completion ritual both walks share: await the settled history,
    # store its outputs, complete the run, and reset the box breaker.
    def await_and_complete(run)
      history = await_completion(run)
      Comfy::BoxListener.store_history_outputs(run, history)
      run.complete!
      Pipelines::Breakers.record_success
    end

    def claim_and_dispatch(run)
      Pipelines::Breakers.check_dispatch!(run)
      return unless Gates.claim!(run, runner_job_id: job_id)

      dispatch(run)
      Gates.dispatch_next
    end

    def dispatch(run)
      dispatch_walk(run)
    rescue StandardError => error
      settle_failure(run, error)
    end

    # The claimed run's walk: expansion (when configured), submit, await,
    # settle. The resume paths share it. Expansion only fires when the
    # run has no expanded prompt yet — a resumed run keeps the expansion
    # it already got; re-rolling it would change the run's content. The
    # gate reads expanded_prompt, never final_prompt: final_prompt falls
    # back to base_prompt (presence-validated at submit), so it is never
    # blank and the stage would never fire.
    def dispatch_walk(run)
      expand_stage(run) if run.expand? && run.expanded_prompt.blank?

      prompt_id = Clients.submit(graph_payload(run))
      run.render_with_prompt!(prompt_id)
      await_and_complete(run)
    end

    # A job killed mid-expansion (worker restart) lands here: the walk
    # resumes from the expansion stage — the idea re-expands, the run
    # submits, the render awaits — and the gate line keeps moving.
    def resume_expanding(run)
      dispatch_walk(run)
    rescue StandardError => error
      settle_failure(run, error)
    ensure
      Gates.dispatch_next
    end

    # Every failure lands here — the run ends visibly with a reason and
    # no claimed run ever strands holding the gate; GoodJob sees a
    # handled job. The breaker is tripped → park; anything else → fail.
    def settle_failure(run, error)
      case error
      when Pipelines::Breakers::Tripped
        park_or_fail(run, error)
      else
        account_stage_failure(error)
        run.fail!(failure_reason(error))
      end
    end

    # A queued run parks as pending (it holds nothing); a run already
    # claimed cannot return to pending, so it fails visibly with the
    # breaker's reason.
    def park_or_fail(run, error)
      if run.status == 'queued'
        run.transition_to!(:pending, reason: error.message)
      else
        run.fail!(error.message)
      end
    end

    # The expansion stage: gated on its endpoint's breaker, recorded on
    # success — the dispatch rescue's accounting covers its failures.
    def expand_stage(run)
      Pipelines::Breakers.check_expansion!
      LLMExpansions.call!(run)
      run.reload
      Pipelines::Breakers.record_expansion_success
    end

    # Which endpoint's breaker a failure strikes. A box-internal failure
    # (unreachable, 5xx, malformed response, errored execution) strikes
    # the box breaker; a box-rejected payload (4xx) or an untyped crash
    # carries no strike.
    # :reek:ControlParameter — dispatching on the error CLASS is the
    # accounting rule; typed rescues would duplicate failure_reason's
    # same branch on message.
    def account_stage_failure(error)
      case error
      when LLMExpansions::Failed, LLMExpansions::TransientError
        Pipelines::Breakers.record_expansion_failure
      when Clients::Unavailable
        Pipelines::Breakers.record_failure
      when Clients::BoxFailure
        Pipelines::Breakers.record_failure('the box is failing')
      end
    end

    def failure_reason(error)
      case error
      when LLMExpansions::Failed, LLMExpansions::TransientError, Clients::Unavailable, Clients::Error
        error.message
      else
        "dispatch crashed: #{ error.class }: #{ error.message }"
      end
    end

    # The graph: the t2i composition linked with the run's model row, its
    # params bag, and the run's prompts and seed. Geometry rides as the
    # composition's knob vocabulary; everything else is params over the
    # model's voice.
    def graph_payload(run)
      Linker.call(
        Comfy::Compositions::T2I,
        model: model_for(run),
        knobs: { width: run.params.width, height: run.params.height },
        # loras RIDE — the LoRAChain dynamic stage reads params[:loras];
        # only triggers are stripped here (they enter via triggered_prompt).
        params: run.params.to_h
          .excluding(:width, :height, :triggers)
          .merge(
            seed: run.seed.to_i,
            positive_prompt: triggered_prompt(run),
            negative_prompt: '',
          ),
      )
    end

    # Trigger phrases ride as a mechanical prefix on the positive prompt
    # — on top of expansion, so the LLM never sees them (chimera's rule,
    # kept): the prefix joins the final prompt at dispatch, never stored
    # as the idea.
    def triggered_prompt(run)
      phrases = run.params.triggers
      return run.final_prompt if phrases.empty?

      "#{ phrases.join(', ') }, #{ run.final_prompt }"
    end

    def model_for(run)
      Comfy::Model.resolve(run.model)
    end

    # Belt and braces: the box listener is the live progress path, but
    # completion confirms via /history — the listener is a shared single
    # point and its absence must never strand a finished run.
    def await_completion(run)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + PROMPT_TIMEOUT

      loop do
        finished = settled_entry(run)
        return finished if finished

        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
          raise Timeout::Error,
            "the box never finished prompt #{ run.prompt_id }"
        end

        sleep POLL_INTERVAL
      end
    end

    # An entry is not a success: the box writes one even when the
    # execution errored or produced nothing (run 57 completed done with
    # an empty outputs list). Only a success settles as done; anything
    # else raises so the rescue settles the failure.
    def settled_entry(run)
      finished = Clients.history(run.prompt_id)[run.prompt_id]
      return if finished.blank?

      status = finished.dig('status', 'status_str')
      return finished if status == 'success'

      raise Comfy::Clients::BoxFailure, prompt_failure_message(run, finished, status)
    end

    # The box's own error text when the history carries one (a CUDA
    # crash names the exception and the node); the bare status is the
    # fallback when no execution_error message was recorded.
    def prompt_failure_message(run, finished, status)
      base = "the box failed prompt #{ run.prompt_id }"
      detail = execution_error_detail(finished)
      return "#{ base } (status: #{ status.inspect })" if detail.blank?

      "#{ base }: #{ detail }"
    end

    def execution_error_detail(finished)
      messages = finished.dig('status', 'messages') || []
      failure = messages.rfind { |type, _| type == 'execution_error' }
      return unless failure

      failure_detail(failure[1] || {})
    end

    def failure_detail(payload)
      exception = payload['exception_type'].to_s
      message = payload['exception_message'].to_s.lines.first.to_s.strip
      [payload['node_type'], exception, message].map(&:presence).compact.join(': ')
    end
  end
end
