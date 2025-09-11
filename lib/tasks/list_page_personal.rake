namespace :db do
  namespace :seed do
    task :list_page_personal_seed => :environment do
      load 'db/seeds/custom_seeds/list_page_personal_seed.rb'
    end
  end
end
  