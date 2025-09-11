# == Schema Information
#
# Table name: songlist_musics
#
#  id          :bigint(8)        not null, primary key
#  music_id    :bigint(8)        not null
#  songlist_id :bigint(8)        not null
#  position    :float            default(0.0)
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class SonglistMusic < ApplicationRecord
  include Cacheable
  include Paginable
  validates :music_id, uniqueness: { scope: :songlist_id }
  belongs_to :music
  belongs_to :songlist
end
