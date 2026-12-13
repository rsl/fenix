# The run's dispatch job: claim the box, dispatch the graph, await the
# render — the whole lifecycle walk happens here, on the runs queue in
# the dedicated jobs process. The web process only enqueues. Retry-on-
# running: a Held claim re-raises for GoodJob's retry, FIFO resumes.
module Comfy
  # :reek:RepeatedConditional -- the failure sites case on the error class
  # by design: parking, strike accounting, and message shaping are three
  # rules over one exception; polymorphic error objects would buy nothing
  # at two endpoints.
  class RunJob < ApplicationJob
    queue_as :runs

    PROMPT_TIMEOUT = 30.minutes
    POLL_INTERVAL = 2

    retry_on Comfy::Gate::Held, wait: 5.seconds, attempts: 360

    # A paused run is waiting for manual resume — its job exits without
    # dispatch; resume re-queues it and a fresh job claims.
    def perform(run)
      return unless dispatchable?(run)

      Pipeline::Breakers.check_dispatch!(run)
      Gate.claim!(run)
      dispatch(run)
    rescue Pipeline::Breakers::Tripped
      run.transition_to!(:pending, reason: 'dispatch is paused — the endpoint breaker is tripped')
    rescue StandardError => error
      # Crashes before dispatch (breaker check, gate claim) must not strand
      # a queued run as a silently discarded job. Held re-raises — the
      # retry law lives outside this net.
      raise if error.is_a?(Comfy::Gate::Held)

      run.fail!("dispatch crashed: #{ error.class }: #{ error.message }")
    end

    # Only a queued run dispatches — paused waits for manual resume,
    # discarded is gone, everything else is already claimed or settled.
    # :reek:UtilityFunction -- stateless on purpose; the job is the caller,
    # the run's columns are the data.
    def dispatchable?(run)
      !run.discarded? && run.status == 'queued'
    end

    private

    def dispatch(run)
      expand_stage(run) if run.expand?

      prompt_id = Client.submit(graph_payload(run))
      run.render_with_prompt!(prompt_id)
      await_completion(run)
      run.complete!
      Pipeline::Breakers.record_success
    rescue StandardError => error
      settle_failure(run, error)
    end

    # Every failure lands here — the run ends visibly with a reason and
    # no claimed run ever strands holding the gate; GoodJob sees a
    # handled job. The breaker is tripped → park; anything else → fail.
    def settle_failure(run, error)
      case error
      when Pipeline::Breakers::Tripped
        run.transition_to!(:pending, reason: 'dispatch is paused — the endpoint breaker is tripped')
      else
        account_stage_failure(error)
        run.fail!(failure_reason(error))
      end
    end

    # The expansion stage: gated on its endpoint's breaker, recorded on
    # success — the dispatch rescue's accounting covers its failures.
    def expand_stage(run)
      Pipeline::Breakers.check_expansion!
      LLMExpansion.call!(run)
      run.reload
      Pipeline::Breakers.record_expansion_success
    end

    # Which endpoint's breaker a failure strikes. Everything else — a
    # box-rejected payload, an untyped crash — carries no strike.
    # :reek:ControlParameter — dispatching on the error CLASS is the
    # accounting rule; typed rescues would duplicate failure_reason's
    # same branch on message.
    def account_stage_failure(error)
      case error
      when LLMExpansion::Failed, LLMExpansion::TransientError
        Pipeline::Breakers.record_expansion_failure
      when Client::Unavailable
        Pipeline::Breakers.record_failure
      end
    end

    def failure_reason(error)
      case error
      when LLMExpansion::Failed, LLMExpansion::TransientError, Client::Unavailable, Client::Error
        error.message
      else
        "dispatch crashed: #{ error.class }: #{ error.message }"
      end
    end

    # The graph: the t2i composition linked with the run's model, its
    # params bag, and the run's prompts and seed. Geometry rides as the
    # composition's knob vocabulary; everything else is params over the
    # model's preset.
    def graph_payload(run)
      Linker.call(
        Comfy::Composition::T2I,
        model: model_for(run),
        knobs: { width: run.params.width, height: run.params.height },
        # loras RIDE — the LoraChain dynamic stage reads params[:loras];
        # only triggers are stripped here (they enter via triggered_prompt).
        params: run.params.to_h.excluding(:width, :height, :triggers).merge(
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
      Comfy::DiffusionModel.resolve(run.model)
    end

    # Belt and braces: the box listener is the live progress path, but
    # completion confirms via /history — the listener is a shared single
    # point and its absence must never strand a finished run.
    def await_completion(run)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + PROMPT_TIMEOUT

      loop do
        entry = Client.history(run.prompt_id)
        return entry if entry[run.prompt_id].present?

        if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
          raise Timeout::Error,
            "the box never finished prompt #{ run.prompt_id }"
        end

        sleep POLL_INTERVAL
      end
    end
  end
end
