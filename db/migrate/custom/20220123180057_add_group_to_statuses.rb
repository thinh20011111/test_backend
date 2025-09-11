class AddGroupToStatuses < ActiveRecord::Migration[6.1]
  def change
    safety_assured { 
      add_reference :statuses, :group, foreign_key: { on_delete: :nullify }
    }
  end
end
