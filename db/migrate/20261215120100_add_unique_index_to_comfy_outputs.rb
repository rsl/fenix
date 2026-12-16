class AddUniqueIndexToComfyOutputs < ActiveRecord::Migration[8.1]
  def change
    add_index :comfy_outputs, %i[run_id node_id variant], unique: true,
      name: 'index_comfy_outputs_on_run_node_variant'
  end
end
