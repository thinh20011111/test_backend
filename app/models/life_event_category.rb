# == Schema Information
#
# Table name: life_event_categories
#
#  id            :bigint(8)        not null, primary key
#  code          :string
#  name          :string
#  parent_id     :bigint(8)
#  url           :string
#  description   :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  video_url     :string
#  dark_mode_url :string
#  example       :string
#
class LifeEventCategory < ApplicationRecord
    has_many :children, foreign_key: :parent_id, class_name: 'LifeEventCategory'
end
