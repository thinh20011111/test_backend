# frozen_string_literal: true

class REST::StatusTagSerializer < ActiveModel::Serializer
  attributes :entity_type, :entity_id, :silent, :name, :position, :mentions_status
  attribute :account_relationships, if: :instance_options?

  def entity_id
    object.entity_id.to_s
  end

  def name
    object.entity[:display_name] || object.entity[:title] if object.entity
  end

  def instance_options?
    !instance_options[:account_relationships].nil? && instance_options[:account_relationships].instance_of?(AccountRelationshipsPresenter)
  end

  def account_relationships
    {
      blocking: !instance_options[:account_relationships].blocking[object.entity_id].nil?,
      blocked_by: !instance_options[:account_relationships].blocked_by[object.entity_id].nil?,
    }
  end
end
