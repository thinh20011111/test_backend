namespace :db do
  namespace :seed do
    task :sync_team_chat_seed => :environment do
      load 'db/seeds/custom_seeds/sync_team_chat_seed.rb'
    end
  end
end
