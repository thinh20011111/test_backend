# == Schema Information
#
# Table name: watch_histories
#
#  id          :bigint(8)        not null, primary key
#  status_id   :bigint(8)        not null
#  account_id  :bigint(8)        not null
#  action_type :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class WatchHistory < ApplicationRecord
  include Cacheable
  enum action_type:  {
    people_reached: 'people_reached',
    engagement: 'engagement',
    link_clicks: 'link_clicks',
    view_3s: 'view_3s',
    view_60s: 'view_60s',
    favourite: 'favourite',
    comment: 'comment',
    impressions: 'impressions',
  }

  belongs_to :status
  belongs_to :account

end
