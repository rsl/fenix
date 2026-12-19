class CreateT2IDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :t2i_drafts do |t|
      t.string :token, null: false
      t.jsonb :form_values, null: false, default: {}
      t.timestamps
    end
    add_index :t2i_drafts, :token, unique: true
  end
end
