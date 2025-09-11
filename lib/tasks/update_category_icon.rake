namespace :db do
  namespace :seed do
    task :update_category_icon_seed => :environment do
      load 'db/seeds/custom_seeds/update_category_icon_seed.rb'
    end
  end
end
