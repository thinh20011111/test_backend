# frozen_string_literal: true

class REST::EarnMoneySerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :account_id, :status, :note, :entity_type

  belongs_to :account, if: :account_type?, serializer: REST::Lightweight::EarnMoneyAccountSerializer
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::EarnMoneyPageSerializer
  belongs_to :group, if: :group_type?, serializer: REST::Lightweight::GroupSerializer
  belongs_to :account_approve, serializer: REST::Lightweight::AccountApproveSerializer

  def id
    object.id.to_s
  end

  def account_id
    object.account_id.to_s
  end

  def account_type?
    object.entity_type == 'Account'
  end

  def page_type?
    object.entity_type == 'Page'
  end

  def group_type?
    object.entity_type == 'Group'
  end
end
