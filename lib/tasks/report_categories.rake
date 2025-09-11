namespace :db do
  namespace :seed do
    task :report_categories_seed => :environment do
      load 'db/seeds/custom_seeds/report_categories_seeds.rb'
    end
  end
end
