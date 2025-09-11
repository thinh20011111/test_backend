class AddColumnComplainId < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!
  ENTITIES = [:accounts, :pages, :groups, :events, :recruits, :projects, :musics]
  def up
    ENTITIES.each do |entity|
      add_reference entity, :complain, index: { algorithm: :concurrently }, null: true
    end
  end
  def down
    ENTITIES.each do |entity|
      remove_column entity, :complain_id
    end
  end
end
