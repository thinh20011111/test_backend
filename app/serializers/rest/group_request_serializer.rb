# frozen_string_literal: true

class REST::GroupRequestSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :answers

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  def answers
    answers = []
    answers_map = instance_options[:answers_map] || {}
    object.group.group_member_questions.each do |question|
      answers.push({}.merge(question_text: question[:question_text], answer: answers_map[[question.id, object.account_id]]&.first&.answer))
    end
    answers
  end
end
