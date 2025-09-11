# frozen_string_literal: true

class REST::Course::CourseInvitationHostSerializer < ActiveModel::Serializer
  attributes :created_at, :status
  belongs_to :target_account, serializer: REST::AccountSerializer
  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :course, serializer: REST::Course::CourseSerializer
end
