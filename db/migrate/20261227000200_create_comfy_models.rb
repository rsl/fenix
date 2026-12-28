class CreateComfyModels < ActiveRecord::Migration[8.1]
  def change
    create_table :comfy_models do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.references :family, null: false, foreign_key: { to_table: :comfy_families }
      t.string :loader_file, null: false
      t.jsonb :piece_selection, null: false, default: {}
      t.jsonb :voice_tweaks, null: false, default: {}
      t.string :lora_folder_root
      t.string :lora_training_marker
      t.datetime :discarded_at

      t.timestamps
    end

    add_index :comfy_models, :slug, unique: true
  end
end
