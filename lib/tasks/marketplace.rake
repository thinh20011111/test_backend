namespace :db do
  namespace :seed do
    task :marketplace_seed => :environment do
      load 'db/seeds/custom_seeds/marketplace_seed.rb'
    end
  end
end
