# == Schema Information
#
# Table name: music_histories
#
#  id         :bigint(8)        not null, primary key
#  music_id   :bigint(8)        not null
#  account_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class MusicHistory < ApplicationRecord
  # after_create :increment_views_count

  belongs_to :account
  belongs_to :music

  # def increment_views_count
  #   music&.increment!(:views_count)
  # end

end
