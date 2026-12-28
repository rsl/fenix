# The lifecycle state machine: a closed status vocabulary and a declared
# transition graph. Illegal transitions raise; failure requires a reason;
# progressing onward clears the reason it carried.
module Comfy
  module Runs
    module Lifecycle
      extend ActiveSupport::Concern

      STATUS_ORDER = %w[queued pending expanding rendering done failed].freeze

      # Dispatch amendment (phase 6): pending is purely the paused state —
      # a breaker trip parks runs there with a reason, manual resume sends
      # them back to queued. The claim moves queued straight to expanding
      # or rendering; a paused run holds nothing (the gate reads
      # GATE_STATUSES, not WORKING_STATUSES).
      TRANSITIONS = {
        queued: %i[pending expanding rendering failed],
        pending: %i[queued],
        expanding: %i[rendering failed],
        rendering: %i[done failed],
        done: %i[],
        failed: %i[],
      }.freeze

      # The states that hold the box — the gate's exclusion set. Pending
      # is paused; it holds nothing.
      GATE_STATUSES = %w[expanding rendering].freeze

      WORKING_STATUSES = %w[pending expanding rendering].freeze

      TERMINAL_STATUSES = %w[done failed].freeze

      included do
        enum :status, STATUS_ORDER.index_by(&:itself)
      end

      def transition_to!(new_status, reason: nil)
        allowed = TRANSITIONS.fetch(status.to_sym)
        if allowed.exclude?(new_status.to_sym)
          raise ArgumentError, "cannot transition a #{ status } run to #{ new_status }"
        end

        self.status_reason =
          case new_status.to_sym
          when :failed
            required_reason(reason)
          when :pending
            reason
          end
        stamp_work_clock(new_status)
        self.status = new_status
        save!
      end

      def note!(reason)
        if WORKING_STATUSES.exclude?(status)
          raise ArgumentError, "reasons are noted on working runs, not #{ status }"
        end

        update!(status_reason: reason)
      end

      def working?
        WORKING_STATUSES.include?(status)
      end

      # The lifecycle's dispatch facts: the claim moves queued → expanding
      # or rendering; when the box assigns the prompt_id, render_with_prompt!
      # stamps it (completing the expansion path's expanding → rendering
      # move) and broadcasts the stage boundary. Workers publish signals,
      # never markup.
      def begin_expanding!
        transition_to!(:expanding)
        broadcast_stage
      end

      def begin_rendering!
        transition_to!(:rendering)
        broadcast_stage
      end

      def render_with_prompt!(prompt_id)
        transition_to!(:rendering) if status == 'expanding'
        self.prompt_id = prompt_id
        save!
        broadcast_stage
      end

      def complete!
        transition_to!(:done)
        broadcast_stage
      end

      def fail!(reason)
        transition_to!(:failed, reason: reason)
        broadcast_stage
      end

      # Broadcasts are stage-boundary signals only — the channel layer
      # reloads surfaces from the record; workers publish, never render.
      def broadcast_stage
        Fenix::Signals.broadcast_stage(self)
      end

      private

      # The work clocks: started_at opens at the first gate status (queue
      # time stays out of every duration), rendering_started_at opens at
      # the render leg — the boundary between the LLM's work and the
      # box's — and finished_at closes the terminal transition, so later
      # writes (discard!) never rewrite a run's durations.
      def stamp_work_clock(new_status)
        self.started_at ||= Time.current if GATE_STATUSES.include?(new_status.to_s)
        self.rendering_started_at ||= Time.current if new_status.to_s == 'rendering'
        self.finished_at ||= Time.current if TERMINAL_STATUSES.include?(new_status.to_s)
      end

      def required_reason(reason)
        raise ArgumentError, 'a failed transition requires a reason' if reason.blank?

        reason
      end
    end
  end
end
