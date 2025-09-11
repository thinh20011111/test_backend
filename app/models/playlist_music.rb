# == Schema Information
#
# Table name: playlist_musics
#
#  id          :bigint(8)        not null, primary key
#  playlist_id :bigint(8)        not null
#  music_id    :bigint(8)        not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class PlaylistMusic < ApplicationRecord
  validates :music_id, uniqueness: { scope: :playlist_id }
  belongs_to :music
  belongs_to :playlist

  after_create :increment_cache_counters
  after_destroy :decrement_cache_counters

  def increment_cache_counters
    playlist&.increment!('musics_count')
  end

  def decrement_cache_counters
    playlist&.decrement!('musics_count')
  end
end
