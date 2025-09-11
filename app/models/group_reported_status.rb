# == Schema Information
#
# Table name: group_reported_statuses
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  status_id  :bigint(8)        not null
#  category   :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class GroupReportedStatus < ApplicationRecord
  belongs_to :group
  belongs_to :account
  belongs_to :status
  has_one :notification, as: :activity, dependent: :destroy

  enum category: { 'Vi phạm quy tắc nhóm' => 1,
   'Nội dung không liên quan' => 2,
   'Tin giả' => 3,
   'Xung đột giữa các thành viên' => 4,
   'Spam' => 5,
   'Quấy rối' => 6,
   'Ngôn ngữ gây thù gét' => 7,
   'Ảnh khỏa thân hoặc hoạt động tình dục' => 8,
   'Bạo lực' => 9,
    'Vấn đề khác' => 10
  }

  after_create :increment_reported_status_count
  after_destroy :decrement_reported_status_count

  def increment_reported_status_count
    group&.increment!(:group_reported_statuses_count)
  end

  def decrement_reported_status_count
    group&.decrement!(:group_reported_statuses_count)
  end

end
