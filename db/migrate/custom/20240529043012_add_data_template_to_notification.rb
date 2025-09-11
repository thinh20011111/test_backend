class AddDataTemplateToNotification < ActiveRecord::Migration[7.0]
  def change
    add_column :notifications, :data_template, :jsonb
  end
end
