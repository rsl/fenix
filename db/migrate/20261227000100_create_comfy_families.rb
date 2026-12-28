class CreateComfyFamilies < ActiveRecord::Migration[8.1]
  def change
    create_table :comfy_families do |t|
      t.string :name, null: false
      t.jsonb :recipe, null: false, default: {}
      t.jsonb :voice_knobs, null: false, default: []
      t.datetime :discarded_at

      t.timestamps
    end
  end
end
