# frozen_string_literal: true

class REST::RequestChangeTitlePageSerializer < ActiveModel::Serializer
  attributes :new_title, :note_admin
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page, serializer: REST::Lightweight::PageSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer
end
