# frozen_string_literal: true

class REST::Lightweight::EventSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :visibility, :status, :start_time, :end_time, :users_interested_count, :users_going_count, :users_maybe_count

  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  attribute :event_relationship, if: :instance_options?
  belongs_to :page_owner, if: :page_relationship?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

  def event_relationship
    status = ''
    if !instance_options[:event_relationships].going_event[object.id].nil?
      status = 'going'
    elsif !instance_options[:event_relationships].interested_event[object.id].nil?
      status = 'interested'
    elsif !instance_options[:event_relationships].maybe_event[object.id].nil?
      status = 'maybe'
    end
    {
      host_event: !instance_options[:event_relationships].host_event[object.id].nil?,
      invitation_host_event: !instance_options[:event_relationships].invitation_host_event[object.id].nil?,
      invitation_event: !instance_options[:event_relationships].invitation_event[object.id].nil?,
      status: status,
    }
  end

  def page_owner
    data = nil
    if object.page_owner.present?
      data = object.page_owner.slice(:id, :title)
      data[:page_relationship] = {
        following: !instance_options[:page_relationships].following_page[object.page_owner_id].nil?,
        like: !instance_options[:page_relationships].like_page[object.page_owner_id].nil?,
        block_page: !instance_options[:page_relationships].block_page[object.page_owner_id].nil?,
        page_block: !instance_options[:page_relationships].page_block[object.page_owner_id].nil?,
      }
    end
    data
  end

  def instance_options?
    !instance_options[:event_relationships].nil? && instance_options[:event_relationships].instance_of?(EventRelationshipsPresenter)
  end

  def page_relationship?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end

  def id
    object.id.to_s
  end
end
