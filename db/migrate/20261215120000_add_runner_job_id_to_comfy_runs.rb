class AddRunnerJobIdToComfyRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :comfy_runs, :runner_job_id, :string
  end
end
