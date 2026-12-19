# GoodJob runs in :external mode — the web process only enqueues; jobs
# execute in the dedicated `bin/good_job` process(es) started by bin/dev.
# Worker queue assignment rides GOOD_JOB_QUEUES in bin/dev (runs, datasets).
Rails.application.config.good_job.execution_mode = :external
# Opt in to the next-major dequeue ordering now (silences the deprecation).
Rails.application.config.good_job.dequeue_query_sort = :scheduled_at
# Cron runs in the jobs process: the daily draft sweep drops expired t2i
# drafts (the session cookie lives 90 days, so older drafts are unreachable).
Rails.application.config.good_job.enable_cron = true
Rails.application.config.good_job.cron = {
  t2i_draft_sweep: {
    cron: '0 4 * * *',
    class: 'T2I::DraftSweepJob',
    description: 'Delete expired t2i form drafts',
  },
}
