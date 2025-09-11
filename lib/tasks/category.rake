namespace :db do
  namespace :seed do
    task :category_seed => :environment do
      load 'db/seeds/custom_seeds/category_seeds.rb'
    end
  end
end