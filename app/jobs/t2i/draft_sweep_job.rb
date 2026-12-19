# Sweeps t2i form drafts whose session token has expired: the cookie lives
# 90 days (session_store.rb expire_after), so a draft older than that is
# unreachable. Draft rows are ephemeral session state, not domain records
# — a bulk delete, no tombstone lifecycle.
module T2I
  class DraftSweepJob < ApplicationJob
    queue_as :runs

    RETENTION = 90.days

    def perform
      T2I::Draft.where(updated_at: ...RETENTION.ago).delete_all
    end
  end
end
