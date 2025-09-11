# == Schema Information
#
# Table name: playlist_histories
#
#  id          :bigint(8)        not null, primary key
#  playlist_id :bigint(8)        not null
#  account_id  :bigint(8)        not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class PlaylistHistory < ApplicationRecord
  after_create :increment_views_count

  belongs_to :account
  belongs_to :playlist

  def increment_views_count
    playlist&.increment!(:views_count)
  end
end
