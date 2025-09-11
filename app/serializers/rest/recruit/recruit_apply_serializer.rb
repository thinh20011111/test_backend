# frozen_string_literal: true

class REST::Recruit::RecruitApplySerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :status, :account_information, :template, :created_at, :updated_at
  belongs_to :recruit, serializer: REST::Recruit::RecruitSerializer
  belongs_to :account, serializer: REST::AccountSerializer, unless: :without_account?

  def without_account?
    instance_options[:without_account].present?
  end
end