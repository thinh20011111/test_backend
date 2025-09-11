namespace :db do
  namespace :seed do
    task :delete_status_of_deleted_group_seed => :environment do
      load 'db/seeds/custom_seeds/delete_status_of_deleted_group_seed.rb'
    end
  end
end
