class AddForbiddenWordToStatus < ActiveRecord::Migration[6.1]
  def change
    add_column :statuses, :forbidden_words, :text
  end
end
