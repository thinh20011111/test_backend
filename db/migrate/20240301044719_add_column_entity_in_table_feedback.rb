class AddColumnEntityInTableFeedback < ActiveRecord::Migration[6.1]
  def change
    add_column :feedbacks, :entity_id, :bigint
  end
end
