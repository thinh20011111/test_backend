namespace :db do
  namespace :seed do
    task :account_general_information => :environment do
      load 'db/seeds/custom_seeds/account_general_information_seeds.rb'
    end
  end
end
