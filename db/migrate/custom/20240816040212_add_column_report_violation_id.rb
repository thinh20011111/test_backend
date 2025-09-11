class AddColumnReportViolationId < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  ENTITIES = [:accounts, :events, :projects, :musics]
  def up
    ENTITIES.each do |entity|
      add_reference entity, :report_violation, index: { algorithm: :concurrently }, null: true
    end
  end
  def down
    ENTITIES.each do |entity|
      remove_reference entity, :report_violation, index: true
    end
  end
end
