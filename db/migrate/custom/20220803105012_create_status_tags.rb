class CreateStatusTags < ActiveRecord::Migration[6.1]
  def change
    create_table :status_tags do |t|
      t.references :status, foreign_key: {on_delete: :cascade }, null: false
      t.bigint :entity_id
      t.string :entity_type
      t.boolean :silent, default: false
      t.timestamps
    end
  end
end
