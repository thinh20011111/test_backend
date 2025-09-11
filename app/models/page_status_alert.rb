# == Schema Information
#
# Table name: page_status_alerts
#
#  id         :bigint(8)        not null, primary key
#  page_id    :bigint(8)        not null
#  status_id  :bigint(8)        not null
#  keywords   :string           not null, is an Array
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  comment_id :bigint(8)
#
class PageStatusAlert < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :page
  belongs_to :status
  belongs_to :comment, optional: true

  after_create :increment_status_alert_count
  after_destroy :decrement_status_alert_count

  def increment_status_alert_count
    page&.increment!(:page_status_alerts_count)
  end

  def decrement_status_alert_count
    page&.decrement!(:page_status_alerts_count)
  end
end
