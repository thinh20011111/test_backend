class AddAuthorToSounds < ActiveRecord::Migration[6.1]
  def change
    add_column :sounds, :author, :string
  end
end
