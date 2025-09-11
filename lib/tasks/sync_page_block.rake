namespace :db do
  namespace :seed do
    task :sync_page_block_seed => :environment do
      load 'db/seeds/custom_seeds/sync_page_block_seed.rb'
    end
  end
end
