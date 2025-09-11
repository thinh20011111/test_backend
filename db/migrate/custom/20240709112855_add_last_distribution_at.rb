class AddLastDistributionAt < ActiveRecord::Migration[7.0]
  def up
    add_column :account_stats, :last_distribution_at, :datetime
    change_column_default :account_stats, :last_distribution_at, from: nil, to: -> { "CURRENT_TIMESTAMP - INTERVAL '5 minutes'" }
    safety_assured do
      execute <<-SQL.squish
        UPDATE account_stats
        SET last_distribution_at = CURRENT_TIMESTAMP - INTERVAL '5 minutes'
        WHERE last_distribution_at IS NULL
      SQL
    end

    add_column :pages, :last_distribution_at, :datetime
    change_column_default :pages, :last_distribution_at, from: nil, to: -> { "CURRENT_TIMESTAMP - INTERVAL '5 minutes'" }
    safety_assured do
      execute <<-SQL.squish
        UPDATE pages
        SET last_distribution_at = CURRENT_TIMESTAMP - INTERVAL '5 minutes'
        WHERE last_distribution_at IS NULL
      SQL
    end
  end

  def down
    remove_column :account_stats, :last_distribution_at
    remove_column :pages, :last_distribution_at
  end
end
