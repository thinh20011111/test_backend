namespace :db do
  namespace :seed do
    task :update_province => :environment do
      load 'db/seeds/custom_seeds/update_province_seeds.rb'
    end
  end
end
