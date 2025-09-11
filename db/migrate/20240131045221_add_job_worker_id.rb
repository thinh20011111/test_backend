class AddJobWorkerId < ActiveRecord::Migration[6.1]
  def change
    add_column :pages, :job_worker_id, :string
  end
end
