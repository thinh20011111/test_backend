class AddBackgroundToStatuses < ActiveRecord::Migration[6.1]
  def change
    add_reference :statuses, :status_background, index: false
  end
end
