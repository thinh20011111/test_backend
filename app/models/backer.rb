# == Schema Information
#
# Table name: backers
#
#  id           :bigint(8)        not null, primary key
#  project_id   :bigint(8)
#  account_id   :bigint(8)
#  donate_value :float            default(0.0)
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  detail_type  :string
#
class Backer < ApplicationRecord
  belongs_to :project
  belongs_to :account
  after_create :increment_backers_count
  after_commit :remove_relationship
  include Paginable

  enum detail_type: {
    donate_project: 'donate_project',
    invest_project: 'invest_project',
  }

  def increment_backers_count
    project&.increment!(:backers_count)
    project&.increment!(:project_donates_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("project_relationship:#{account_id}:#{project_id}")
  end
end
