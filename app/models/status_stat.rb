# frozen_string_literal: true
# == Schema Information
#
# Table name: status_stats
#
#  id                   :bigint(8)        not null, primary key
#  status_id            :bigint(8)        not null
#  replies_count        :bigint(8)        default(0), not null
#  reblogs_count        :bigint(8)        default(0), not null
#  favourites_count     :bigint(8)        default(0), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  custom_likes_count   :integer
#  custom_hahas_count   :integer
#  custom_angrys_count  :integer
#  custom_loves_count   :integer
#  custom_sads_count    :integer
#  custom_wows_count    :integer
#  custom_yays_count    :integer
#  replies_total        :bigint(8)        default(0)
#  impressions          :bigint(8)        default(0)
#  people_reached       :bigint(8)        default(0)
#  engagement           :bigint(8)        default(0)
#  link_clicks          :bigint(8)        default(0)
#  view_3s              :bigint(8)        default(0)
#  view_60s             :bigint(8)        default(0)
#  viewers              :bigint(8)        default(0)
#  custom_comment_count :integer
#  commenters_count     :bigint(8)        default(0)
#  reblogers_count      :bigint(8)        default(0)
#

class StatusStat < ApplicationRecord
  belongs_to :status, inverse_of: :status_stat

  after_commit :reset_parent_cache

  private

  def reset_parent_cache
    Rails.cache.write("statuses/#{status_id}", Status.with_includes.find_by(id: status_id))
  end
end
