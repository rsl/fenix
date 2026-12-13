# The dispatch gate: one run on the box at a time, FIFO. A claim moves
# queued → expanding (or straight to rendering when no expansion is
# configured); when any run holds the box the claim raises Held and the
# job retries — retry-on-running is how the FIFO queue resumes. Paused
# (pending) runs hold nothing: the gate reads GATE_STATUSES, so a queue
# paused by a breaker still leaves the box free.
module Comfy
  class Gate
    class Held < StandardError; end

    # :reek:MissingSafeMethod — raising Held IS the safe contract: the
    # caller is GoodJob's retry loop, and a query-style twin would invite
    # check-then-claim races.
    def self.claim!(run)
      raise Held, 'another run holds the box' if holding?

      run.expand? ? run.begin_expanding! : run.begin_rendering!
    end

    def self.holding?
      Comfy::Run.exists?(status: Comfy::Run::Lifecycle::GATE_STATUSES)
    end
  end
end
