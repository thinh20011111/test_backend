class AddExtraBodyToStatuses < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :extra_body, :jsonb, null: true, default: nil
  end
end
