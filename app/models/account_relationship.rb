# == Schema Information
#
# Table name: account_relationships
#
#  id                       :bigint(8)        not null, primary key
#  account_id               :bigint(8)
#  partner_id               :bigint(8)
#  relationship_category_id :bigint(8)
#  start_date               :date
#  visibility               :integer
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  status                   :integer
#
class AccountRelationship < ApplicationRecord
  belongs_to :account
  belongs_to :partner, class_name: 'Account', optional: true
  belongs_to :relationship_category
  enum status: [:pending, :approved, :rejected], _suffix: :status
  enum visibility: [:public, :friend, :private], _suffix: :visibility
end
