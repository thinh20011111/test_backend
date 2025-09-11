# == Schema Information
#
# Table name: group_member_questions
#
#  id            :bigint(8)        not null, primary key
#  account_id    :bigint(8)        not null
#  group_id      :bigint(8)        not null
#  question_text :text
#  question_type :integer
#  options       :string           default([]), not null, is an Array
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class GroupMemberQuestion < ApplicationRecord
  belongs_to :group
  belongs_to :account
  has_many :answers, class_name: "GroupMemberAnswer", foreign_key: 'question_id'
  enum question_type: [:checkboxes, :multiple_choice, :written_answer], _suffix: :question_type

  validates :question_text, presence: true
end
