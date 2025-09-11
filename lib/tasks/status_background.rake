namespace :db do
  namespace :seed do
    task :status_background => :environment do
      load 'db/seeds/custom_seeds/status_background_seeds.rb'
    end
  end
end
