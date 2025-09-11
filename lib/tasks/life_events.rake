namespace :db do
  namespace :seed do
    task :life_events_seed => :environment do
      load 'db/seeds/custom_seeds/life_event_seeds.rb'
    end
  end
end
