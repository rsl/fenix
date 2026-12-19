# The run records which model the visitor chose — dispatch resolves the
# DiffusionModel from it. One model today; the column exists so the form
# can surface the choice and i2i slots in as a sibling later.
class AddModelToComfyRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :comfy_runs, :model, :string, null: false, default: 'krea_2'
  end
end
