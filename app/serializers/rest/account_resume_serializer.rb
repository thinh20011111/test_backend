# frozen_string_literal: true

class REST::AccountResumeSerializer < ActiveModel::Serializer

  attributes :id, :title, :account_information, :template
  belongs_to :account, serializer: REST::AccountSerializer
end
