# == Schema Information
#
# Table name: group_status_alerts
#
#  id         :bigint(8)        not null, primary key
#  status_id  :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  keywords   :string           not null, is an Array
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  deleted_at :datetime
#  comment_id :bigint(8)
#
class GroupStatusAlert < ApplicationRecord
  include Discard::Model
  include Paginable
  include Cacheable
  belongs_to :group
  belongs_to :status
  belongs_to :comment, optional: true

  self.discard_column = :deleted_at

  after_create :increment_status_alert_count
  after_destroy :decrement_status_alert_count

  def increment_status_alert_count
    group&.increment!(:group_status_alerts_count)
  end

  def decrement_status_alert_count
    group&.decrement!(:group_status_alerts_count)
  end
end
