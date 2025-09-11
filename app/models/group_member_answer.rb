# == Schema Information
#
# Table name: group_member_answers
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  question_id :bigint(8)        not null
#  answer      :text             default([]), is an Array
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class GroupMemberAnswer < ApplicationRecord
  belongs_to :account
  belongs_to :question, class_name: 'GroupMemberQuestion', foreign_key: 'question_id', optional:true
  scope :by_account, ->(account_id) { where(account_id: account_id) }
end
