class AddCustomVoteTypeFavourites < ActiveRecord::Migration[6.1]
  def change
     add_column :favourites, :custom_vote_type, :string, null: true, default: nil
  end
end
