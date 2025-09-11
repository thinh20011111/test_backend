# == Schema Information
#
# Table name: page_groups
#
#  id         :bigint(8)        not null, primary key
#  page_id    :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class PageGroup < ApplicationRecord
  validates :page_id, presence: true
  validates :group_id, presence: true

  belongs_to :group
  belongs_to :page
end
