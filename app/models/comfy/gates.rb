# The dispatch gate: one run on the box at a time, FIFO. A claim moves
# queued → expanding (or straight to rendering when no expansion is
# configured). Two refusals hold the line: the box is held, or an older
# run is still queued — the claim is earned by queue position, not by
# which job's retry lands first, so a backlog can't be jumped. The
# release side keeps the line moving: when a run settles, dispatch_next
# hands the oldest queued run a fresh job. Paused (pending) runs hold
# nothing: the gate reads GATE_STATUSES, so a queue paused by a breaker
# still leaves the box free.
module Comfy
  module Gates
    # Postgres advisory-lock key serializing claim! across jobs processes.
    GATE_LOCK_KEY = 320_001

    # :reek:MissingSafeMethod — raising Held IS the safe contract: the
    # caller is GoodJob's retry loop, and a query-style twin would invite
    # check-then-claim races.
    def self.claim!(run, runner_job_id: nil)
      Comfy::Run.transaction do
        acquire_gate_lock!
        claim_locked_run(run, runner_job_id)
      end
    end

    # The release-side hook: hand the oldest queued run a fresh job. A
    # settling run calls this; resume! calls it after unpausing. Duplicate
    # calls are harmless — a job for a run that is no longer queued
    # returns without dispatching. Discarded runs are out of the line:
    # a tombstoned run still reads status queued, and counting it here
    # handed jobs to runs that can never dispatch (the 2026-12-14 stall).
    def self.dispatch_next
      next_run = Comfy::Run.where(discarded_at: nil).where(status: 'queued').order(:id).first
      return unless next_run
      return if unfinished_job_for?(next_run)

      Comfy::RunJob.perform_later(next_run)
    end

    def self.holding?
      Comfy::Run.where(discarded_at: nil).exists?(status: Comfy::Runs::Lifecycle::GATE_STATUSES)
    end

    def self.older_queued_run?(run)
      Comfy::Run.where(discarded_at: nil).where(status: 'queued').exists?(id: ...run.id)
    end

    # The checks and the transition are one atomic step under a
    # transaction-scoped advisory lock: two jobs landing in the same
    # instant (runs 70/71, 2026-12-14) otherwise both pass holding?
    # and claim the box together. A job that can't take the lock
    # retries — it is a Held like any other.
    def self.acquire_gate_lock!
      locked = ActiveModel::Type::Boolean.new.cast(
        Comfy::Run.connection.select_value(
          "SELECT pg_try_advisory_xact_lock(#{ GATE_LOCK_KEY })",
        ),
      )
      raise Held, 'the gate is being claimed' unless locked
    end
    private_class_method :acquire_gate_lock!

    def self.claim_locked_run(run, runner_job_id)
      run.lock!
      return if run.status != 'queued' || run.discarded?

      raise Held, 'another run holds the box' if holding?
      raise Held, 'an older run is still queued' if older_queued_run?(run)

      run.runner_job_id = runner_job_id
      run.expand? ? run.begin_expanding! : run.begin_rendering!
      run
    end
    private_class_method :claim_locked_run

    # A run with an unfinished dispatch job — including a Held retry —
    # already has an owner; enqueueing a fresh job beside it created two
    # live jobs for the same run.
    def self.unfinished_job_for?(run)
      GoodJob::Job.where(finished_at: nil)
        .exists?(["serialized_params -> 'arguments' -> 0 ->> '_aj_globalid' = ?", run.to_global_id.to_param])
    end
    private_class_method :unfinished_job_for?
  end
end
