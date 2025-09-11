namespace :db do
  namespace :seed do
    task :music_report_category => :environment do
      load 'db/seeds/custom_seeds/music_report_category_seeds.rb'
    end
  end
end
