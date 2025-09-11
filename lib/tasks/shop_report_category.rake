namespace :db do
  namespace :seed do
    task :shop_report_category_seed => :environment do
      load 'db/seeds/custom_seeds/shop_report_category_seed.rb'
    end
  end
end
