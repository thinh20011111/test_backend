# == Schema Information
#
# Table name: music_categories
#
#  id                 :bigint(8)        not null, primary key
#  text               :string
#  avatar_url         :string
#  banner_url         :string
#  code               :string
#  color              :string
#  parent_category_id :bigint(8)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class MusicCategory < ApplicationRecord
    has_many :playlists
    has_many :children,  class_name: 'MusicCategory', foreign_key: 'parent_category_id'
end
