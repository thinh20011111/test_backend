# == Schema Information
#
# Table name: earn_moneys
#
#  id                 :bigint(8)        not null, primary key
#  account_id         :bigint(8)
#  entity_id          :bigint(8)        not null
#  entity_type        :string           not null
#  status             :string           not null
#  note               :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  from_account_id    :bigint(8)
#  account_approve_id :bigint(8)
#
class EarnMoney < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :account, foreign_key: 'entity_id', optional: true
  belongs_to :page, foreign_key: 'entity_id', optional: true
  belongs_to :group, foreign_key: 'entity_id', optional: true
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  
  enum entity_type: {
    Account: 'Account',
    Page: 'Page',
    Group: 'Group',
  }

  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }
end
