# frozen_string_literal: true

class REST::Lightweight::StatusAlertSerializer < ActiveModel::Serializer
  attributes :id, :created_at, :backdated_time, :content, :visibility, :post_type, :in_reply_to_id, :favourites_count, :view_3s, :course_id, :share_product_or_course, :count_report
  attribute :in_reply_to_parent_id
  attribute :account_relationships, if: :with_account_relationship?

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::PageSerializer

  def id
    object.id.to_s
  end

  def in_reply_to_id
    object.in_reply_to_id&.to_s
  end

  def in_reply_to_parent_id
    object&.thread&.in_reply_to_id&.to_s
  end

  def in_page_or_group?
    object.page || object.group
  end

  def with_account_relationship?
    !instance_options[:account_relationships].nil?
  end

  def account_relationships
    {
      following: instance_options[:account_relationships].following[object.account_id] ? true : false,
      blocking: !instance_options[:account_relationships].blocking[object.account_id].nil? || !instance_options[:account_relationships].blocking[object.share_status_account_id].nil?,
      blocked_by: !instance_options[:account_relationships].blocked_by[object.account_id].nil? || !instance_options[:account_relationships].blocked_by[object.share_status_account_id].nil?,
    }
  end

  # def attributes(*args)
  #   super.reject { |k, v| v.blank? }
  # end
end
