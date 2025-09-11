class RemovePagePinAndGroupPin < ActiveRecord::Migration[6.1]
  def up
    drop_table :page_pined_statuses
    drop_table :group_pinned_statuses
  end
end
