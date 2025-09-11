namespace :db do
  namespace :seed do
    task :activity_status_seed => :environment do
      load 'db/seeds/custom_seeds/activity_status_seeds.rb'
    end
  end
end