# The breaker operations over the per-endpoint rows: check before use,
# record outcomes, trip and park. Three consecutive endpoint failures
# trip a breaker; a tripped breaker stops dispatch into real pending
# (paused) runs — visible, honest, resumable only by hand. Two endpoints
# today: the box and the pipeline LLM (expansion).
module Pipelines
  module Breakers
    TRIP_THRESHOLD = 3

    BOX_ENDPOINT = 'comfy_box'
    EXPANSION_ENDPOINT = 'llm_pipeline'

    # Dispatch's gate: a tripped box breaker raises — the job parks the run.
    # An expanding run also checks the expansion endpoint before the gate
    # claims it, so a tripped expansion breaker parks the run instead of
    # stranding it in a claimed state.
    def self.check_dispatch!(run)
      raise Tripped, tripped_reason(box_breaker) if box_breaker.tripped?

      raise Tripped, tripped_reason(expansion_breaker) if run.expand? && expansion_breaker.tripped?
    end

    # Expansion's gate, same law on the LLM endpoint's row.
    def self.check_expansion!
      raise Tripped, tripped_reason(expansion_breaker) if expansion_breaker.tripped?
    end

    # The box failed — unreachable at the network level, or answering
    # with an internal failure: one strike on the box breaker; the third
    # parks the whole queue.
    def self.record_failure(reason_prefix='the box is unreachable')
      strike(box_breaker, reason_prefix)
    end

    # The expansion endpoint failed a run (transient exhausted or
    # permanent): one strike on its row; the third parks the queue.
    def self.record_expansion_failure
      strike(expansion_breaker, 'the expansion endpoint is failing')
    end

    # The pause notice's fact: the tripped endpoint's reason, nil while
    # dispatch is open. Box first — a box outage stops the whole queue.
    def self.pause_reason
      breaker = [box_breaker, expansion_breaker].detect(&:tripped?)
      tripped_reason(breaker) if breaker
    end

    # The box answered: strikes reset.
    def self.record_success
      clear(box_breaker)
    end

    def self.record_expansion_success
      clear(expansion_breaker)
    end

    # Manual resume: untrip every endpoint and send the paused runs
    # back to queued in original order. Never called automatically —
    # no background probe. The parked queue is shared FIFO, so a
    # resume untrips both endpoints together.
    def self.resume!
      [box_breaker, expansion_breaker].each do |breaker|
        breaker.update!(consecutive_failures: 0, tripped_at: nil, last_reason: nil)
      end
      Comfy::Run.where(status: 'pending', discarded_at: nil).order(:id).find_each do |run|
        run.transition_to!(:queued)
      end
      # The unparked runs have no live jobs — their original dispatch
      # jobs exited while paused. The gate hands the oldest a fresh one.
      Comfy::Gates.dispatch_next
    end

    def self.box_breaker
      breaker(BOX_ENDPOINT)
    end
    private_class_method :box_breaker

    def self.expansion_breaker
      breaker(EXPANSION_ENDPOINT)
    end
    private_class_method :expansion_breaker

    def self.breaker(endpoint)
      Pipelines::Breaker.find_or_create_by!(endpoint: endpoint)
    end
    private_class_method :breaker

    def self.strike(breaker, reason_prefix)
      count = breaker.consecutive_failures + 1
      reason = "#{ reason_prefix } (#{ count } consecutive failures)"
      if count >= TRIP_THRESHOLD
        breaker.update!(consecutive_failures: count, tripped_at: Time.current, last_reason: reason)
        park_queued_runs(reason)
      else
        breaker.update!(consecutive_failures: count, last_reason: reason)
      end
    end
    private_class_method :strike

    def self.clear(breaker)
      breaker.update!(consecutive_failures: 0, last_reason: nil) if breaker.consecutive_failures.positive?
    end
    private_class_method :clear

    def self.tripped_reason(breaker)
      breaker.last_reason || 'the endpoint breaker is tripped'
    end
    private_class_method :tripped_reason

    def self.park_queued_runs(reason)
      Comfy::Run.where(status: 'queued', discarded_at: nil).order(:id).find_each do |run|
        run.transition_to!(:pending, reason: reason)
      end
    end
    private_class_method :park_queued_runs
  end
end
