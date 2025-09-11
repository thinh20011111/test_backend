# == Schema Information
#
# Table name: recruit_applies
#
#  id                  :bigint(8)        not null, primary key
#  recruit_id          :bigint(8)        not null
#  account_id          :bigint(8)        not null
#  status              :string
#  template            :text
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_information :jsonb
#
class RecruitApply < ApplicationRecord
  validates :recruit_id, uniqueness: { scope: :account_id }
  after_create :increment_applies_count
  after_destroy :decrement_applies_count
  after_commit :remove_relationship
  belongs_to :recruit
  belongs_to :account
  include Paginable

  enum status: {
    pending: 'Pending',
    rejected: 'Rejected',
    approved: 'Approved',
  }
  
  def increment_applies_count
    recruit&.increment!(:candidates_count)
    recruit&.increment!(:recruit_applys_count)
  end

  def decrement_applies_count
    recruit&.decrement!(:candidates_count)
    recruit&.decrement!(:recruit_applys_count)
  end

  def remove_relationship
    Rails.cache.delete_matched("recruit_relationships:#{account_id}:#{recruit_id}")
  end
end
