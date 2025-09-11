class AddPositionToStatusTag < ActiveRecord::Migration[6.1]
  def change
    add_column :status_tags, :position, :string
  end
end
