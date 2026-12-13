class AddRenderingStartedAtToComfyRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :comfy_runs, :rendering_started_at, :datetime
  end
end
