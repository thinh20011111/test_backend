class CreatePlaces < ActiveRecord::Migration[6.1]
  def change
    create_table :places do |t|
      t.string :business_status, null: true
      t.string :formatted_address, null: true
      t.string :icon, null: true
      t.string :icon_background_color, null: true
      t.string :icon_mask_base_uri, null: true
      t.string :name, null: true
      t.boolean :permanently_closed, null: false, default: true
      t.jsonb :photos
      t.string :place_id, null:true
      t.jsonb :plus_code, null:true
      t.float :rating, null:true
      t.string :reference, null:true
      t.jsonb :types, null:true
      t.string :user_ratings_total, null:true
      t.column  :location, :geometry
      t.column :northeast, :geometry
      t.column :southwest, :geometry
      t.belongs_to :account, foreign_key: { on_delete: :nullify }, null: true
      t.timestamps
    end
  end
end
