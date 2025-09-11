namespace :db do
  namespace :seed do
    task :push_user_gorse_seed => :environment do
      load 'db/seeds/custom_seeds/push_user_gorse_seed.rb'
    end
  end
end
