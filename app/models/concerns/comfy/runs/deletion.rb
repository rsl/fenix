# The deletion lifecycle: discard classifies by state first (a working
# run owes the box its completion), then tombstones with discarded_at —
# children untouched, refs unbroken. Purge is separate, manual, and
# refuses while any other record still references the run.
module Comfy
  module Runs
    module Deletion
      extend ActiveSupport::Concern

      # Queued runs owe nothing; paused runs hold nothing (the breaker
      # parks them, resume re-queues) — both discard. A working run owes
      # the box its completion; a finished one keeps its tombstone story.
      DISCARDABLE_STATUSES = %w[queued pending done failed].freeze
      # The rail's "waiting" family — the states a clear sweeps.
      WAITING_STATUSES = %w[queued pending].freeze

      class_methods do
        def discard_waiting!
          where(status: WAITING_STATUSES).find_each(&:discard!)
        end
      end

      def discardable?
        DISCARDABLE_STATUSES.include?(status)
      end

      def discard!
        unless discardable?
          raise ArgumentError, "a #{ status } run owes the box its completion; it cannot discard"
        end

        update!(discarded_at: Time.current)
      end

      def discarded?
        discarded_at.present?
      end

      def purgeable?
        discarded? && inbound_sources.empty?
      end

      def purge!
        raise ArgumentError, 'purge requires a discarded run' unless discarded?
        raise ArgumentError, 'inbound refs still point at this run' unless inbound_sources.empty?

        destroy!
      end

      private

      def inbound_sources
        Comfy::Source.where(ref_gid: to_gid.to_s).where.not(run_id: id)
      end
    end
  end
end
