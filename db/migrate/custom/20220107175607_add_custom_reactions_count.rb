class AddCustomReactionsCount < ActiveRecord::Migration[6.1]
  def change
    add_column :status_stats, :custom_likes_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_hahas_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_angrys_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_loves_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_sads_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_wows_count, :integer, null: true, default: nil
    add_column :status_stats, :custom_yays_count, :integer, null: true, default: nil
  end
end
