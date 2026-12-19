# The phase 1 domain core, straight from the approved values walkthrough:
# comfy_runs (STI base + T2I columns on the shared table), comfy_sources
# (GID refs), comfy_outputs (attachments via Active Storage), and
# pipeline_breakers (endpoint-agnostic rows, not code paths).
class CreateDomainCore < ActiveRecord::Migration[8.1]
  def change
    create_table :comfy_runs do |t|
      t.string :type, null: false
      t.string :status, null: false, default: "queued"
      t.text :status_reason
      t.string :prompt_id
      # Seeds reach the full ComfyUI range (0..2^64-1), which overflows a
      # bigint — stored as the exact decimal string the record used.
      t.string :seed
      # Nullable by AR's serialize contract: a value equal to the coder's
      # default serializes back to NULL, and load(nil) restores the default.
      t.jsonb :params

      # T2I columns, universal to the class (values walkthrough).
      t.text :base_prompt
      t.text :expanded_prompt
      t.text :negative_prompt
      t.string :expander_class
      t.string :expander_depth

      t.timestamps
    end

    create_table :comfy_sources do |t|
      t.references :run,
                   null: false,
                   foreign_key: { to_table: :comfy_runs },
                   index: { name: "index_comfy_sources_on_run_id_and_variant" }
      t.string :ref_gid, null: false
      t.string :variant, null: false

      t.timestamps
    end

    create_table :comfy_outputs do |t|
      t.references :run,
                   null: false,
                   foreign_key: { to_table: :comfy_runs },
                   index: { name: "index_comfy_outputs_on_run_id_and_variant" }
      t.string :variant, null: false
      t.string :node_id, null: false

      t.timestamps
    end

    create_table :pipeline_breakers do |t|
      t.string :endpoint, null: false
      t.integer :consecutive_failures, null: false, default: 0
      t.datetime :tripped_at
      t.text :last_reason

      t.timestamps
    end

    add_index :pipeline_breakers, :endpoint, unique: true
    add_index :comfy_runs, :status
  end
end
