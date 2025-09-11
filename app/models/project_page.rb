# == Schema Information
#
# Table name: project_pages
#
#  id         :bigint(8)        not null, primary key
#  project_id :bigint(8)        not null
#  page_id    :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class ProjectPage < ApplicationRecord
  validates :page_id, uniqueness: { scope: :project_id }
  belongs_to :project
  belongs_to :page
end
