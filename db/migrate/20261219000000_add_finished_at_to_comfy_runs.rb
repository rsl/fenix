class AddFinishedAtToComfyRuns < ActiveRecord::Migration[8.1]
  def up
    add_column :comfy_runs, :finished_at, :datetime
    execute "UPDATE comfy_runs SET finished_at = updated_at WHERE status IN ('done', 'failed')"
  end

  def down
    remove_column :comfy_runs, :finished_at
  end
end
