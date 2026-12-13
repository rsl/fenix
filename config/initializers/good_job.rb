# GoodJob runs in :external mode — the web process only enqueues; jobs
# execute in the dedicated `bin/good_job` process(es) started by bin/dev.
# Worker queue assignment rides GOOD_JOB_QUEUES in bin/dev (runs, datasets).
Rails.application.config.good_job.execution_mode = :external
# Opt in to the next-major dequeue ordering now (silences the deprecation).
Rails.application.config.good_job.dequeue_query_sort = :scheduled_at
