# frozen_string_literal: true

class REST::Recruit::RecruitFollowerSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :recruit_id, :created_at, :updated_at
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

end