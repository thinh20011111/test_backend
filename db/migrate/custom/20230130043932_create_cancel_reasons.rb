class CreateCancelReasons < ActiveRecord::Migration[6.1]
  def change
    create_table :cancel_reasons do |t|
      t.string :text, null: false
      t.string :cancel_type, null: false
      t.timestamps
    end
  end
end
