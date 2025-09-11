class ChangeNullableTextStatus < ActiveRecord::Migration[6.1]
  def change
    change_column :statuses, :text, :text, null: true
  end
end
