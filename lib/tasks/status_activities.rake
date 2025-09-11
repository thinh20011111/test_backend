namespace :db do
  namespace :seed do
    task :status_activity_seed => :environment do
      load 'db/seeds/custom_seeds/status_activity_seeds.rb'
    end
  end
end
