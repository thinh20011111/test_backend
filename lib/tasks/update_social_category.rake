namespace :db do
  namespace :seed do
    task :update_social_category => :environment do
      load 'db/seeds/custom_seeds/update_social_category_seeds.rb'
    end
  end
end
