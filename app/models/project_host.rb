# == Schema Information
#
# Table name: project_hosts
#
#  id            :bigint(8)        not null, primary key
#  project_id    :bigint(8)        not null
#  account_id    :bigint(8)        not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  page_owner_id :bigint(8)
#
class ProjectHost < ApplicationRecord
  include Paginable
  after_commit :remove_relationship
  belongs_to :account
  belongs_to :project
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true

  def remove_relationship
    Rails.cache.delete_matched("project_relationship:#{account_id}:#{project_id}")
  end
end
