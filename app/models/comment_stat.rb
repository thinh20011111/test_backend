# == Schema Information
#
# Table name: comment_stats
#
#  id                  :bigint(8)        not null, primary key
#  comment_id          :bigint(8)        not null
#  replies_count       :bigint(8)        default(0)
#  favourites_count    :bigint(8)        default(0)
#  custom_likes_count  :bigint(8)        default(0)
#  custom_hahas_count  :bigint(8)        default(0)
#  custom_angrys_count :bigint(8)        default(0)
#  custom_loves_count  :bigint(8)        default(0)
#  custom_sads_count   :bigint(8)        default(0)
#  custom_wows_count   :bigint(8)        default(0)
#  custom_yays_count   :bigint(8)        default(0)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  commenters_count    :integer          default(0)
#
class CommentStat < ApplicationRecord
end
