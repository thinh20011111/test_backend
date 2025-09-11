# == Schema Information
#
# Table name: music_authors
#
#  id         :bigint(8)        not null, primary key
#  music_id   :bigint(8)        not null
#  account_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class MusicAuthor < ApplicationRecord
  after_commit :remove_relationship
  belongs_to :account
  belongs_to :music

  def remove_relationship
    Rails.cache.delete_matched("music_relationship:#{account_id}:#{music_id}")
  end
end
