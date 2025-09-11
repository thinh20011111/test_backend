namespace :db do
  namespace :seed do
    task create_user: :environment do
      load 'db/seeds/custom_seeds/create_user_seed.rb'
    end
  end
end
