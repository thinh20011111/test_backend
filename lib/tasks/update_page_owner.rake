namespace :db do
  namespace :seed do
    task :update_page_owner_seed => :environment do
      load 'db/seeds/custom_seeds/update_page_owner_seed.rb'
    end
  end
end
