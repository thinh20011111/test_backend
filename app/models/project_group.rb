# == Schema Information
#
# Table name: project_groups
#
#  id         :bigint(8)        not null, primary key
#  project_id :bigint(8)        not null
#  group_id   :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ProjectGroup < ApplicationRecord
  validates :group_id, uniqueness: { scope: :project_id }
  belongs_to :project
  belongs_to :group
end
