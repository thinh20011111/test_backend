class CreateProductSearchHistories < ActiveRecord::Migration[6.1]
  def change
    create_table :product_search_histories do |t|
      t.references :account, null: false, foreign_key: true
      t.string :search_params
      t.timestamps
    end
  end
end
