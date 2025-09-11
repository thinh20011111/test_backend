namespace :db do
  namespace :seed do
    task :update_music_category => :environment do
      load 'db/seeds/custom_seeds/update_music_category_seeds.rb'
    end
  end
end
