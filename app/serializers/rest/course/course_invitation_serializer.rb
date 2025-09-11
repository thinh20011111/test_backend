# frozen_string_literal: true

class REST::Course::CourseInvitationSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :target_account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :course, serializer: REST::Course::CourseSerializer
end
