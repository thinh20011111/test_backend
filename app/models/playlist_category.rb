# == Schema Information
#
# Table name: playlist_categories
#
#  id                :bigint(8)        not null, primary key
#  playlist_id       :bigint(8)        not null
#  music_category_id :bigint(8)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
class PlaylistCategory < ApplicationRecord
    belongs_to :music
    belongs_to :music_category
end
