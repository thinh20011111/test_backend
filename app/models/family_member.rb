# == Schema Information
#
# Table name: family_members
#
#  id                              :bigint(8)        not null, primary key
#  account_id                      :bigint(8)
#  partner_id                      :bigint(8)
#  family_relationship_category_id :bigint(8)
#  start_date                      :date
#  visibility                      :integer
#  status                          :integer
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#
class FamilyMember < ApplicationRecord
  belongs_to :account
  belongs_to :partner, class_name: 'Account'
  belongs_to :family_relationship_category
  enum status: [:pending, :approved, :rejected], _suffix: :status
  enum visibility: [:public, :friend, :private], _suffix: :visibility
end
