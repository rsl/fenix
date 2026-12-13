class AddStartedAtToComfyRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :comfy_runs, :started_at, :datetime
  end
end
