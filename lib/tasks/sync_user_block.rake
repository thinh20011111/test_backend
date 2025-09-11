namespace :db do
  namespace :seed do
    task :sync_user_block_seed => :environment do
      load 'db/seeds/custom_seeds/sync_user_block_seed.rb'
    end
  end
end
