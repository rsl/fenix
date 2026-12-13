# The lifecycle state machine: a closed status vocabulary and a declared
# transition graph. Illegal transitions raise; failure requires a reason;
# progressing onward clears the reason it carried.
module Comfy
  class Run
    module Lifecycle
      extend ActiveSupport::Concern

      STATUS_ORDER = %w[queued pending expanding rendering done failed].freeze

      TRANSITIONS = {
        queued: %i[pending],
        pending: %i[expanding rendering failed],
        expanding: %i[rendering failed],
        rendering: %i[done failed],
        done: %i[],
        failed: %i[],
      }.freeze

      WORKING_STATUSES = %w[pending expanding rendering].freeze

      included do
        enum :status, STATUS_ORDER.index_by(&:itself)
      end

      def transition_to!(new_status, reason: nil)
        allowed = TRANSITIONS.fetch(status.to_sym)
        if allowed.exclude?(new_status.to_sym)
          raise ArgumentError, "cannot transition a #{ status } run to #{ new_status }"
        end

        self.status_reason = new_status.to_sym == :failed ? required_reason(reason) : nil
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

      private

      def required_reason(reason)
        raise ArgumentError, 'a failed transition requires a reason' if reason.blank?

        reason
      end
    end
  end
end
