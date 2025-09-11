# frozen_string_literal: true

class REST::Page::PageBlockSerializer < ActiveModel::Serializer
  attributes :id, :created_at
  belongs_to :target_account, serializer: REST::AccountSerializer
  belongs_to :account, serializer: REST::AccountSerializer
end
