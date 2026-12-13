# The tombstone column for the deletion lifecycle: discard stamps it,
# purge requires it.
class AddDiscardedAtToComfyRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :comfy_runs, :discarded_at, :datetime
  end
end
