class AddPUniqueToDistributions < ActiveRecord::Migration[6.1]
  disable_ddl_transaction!
  def change
    add_index :distributions, [:entity_id, :account_id, :entity_type, :key], unique: true, algorithm: :concurrently, name: 'index_distributes_on_entity_id_and_account_id_and_key'
  end
end
