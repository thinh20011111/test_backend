# frozen_string_literal: true

class REST::GroupMemberQuestionSerializer < ActiveModel::Serializer
  attributes :id, :question_text, :question_type, :options
end
