# == Schema Information
#
# Table name: page_statistics
#
#  id                :bigint(8)        not null, primary key
#  page_id           :bigint(8)        not null
#  time_range        :string           not null
#  time_identity     :integer          not null
#  post_count        :integer
#  interaction_count :bigint(8)
#  new_follow_count  :integer
#
class PageStatistic < ApplicationRecord
  enum time_range: {
    week: 'week',
    month: 'month',
  }
  belongs_to :page
end
