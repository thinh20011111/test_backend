namespace :db do
  namespace :seed do
    task :update_source_transaction_seed => :environment do
      load 'db/seeds/custom_seeds/update_source_transaction_seed.rb'
    end
  end
end
