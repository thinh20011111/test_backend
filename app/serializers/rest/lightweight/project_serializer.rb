# frozen_string_literal: true

class REST::Lightweight::ProjectSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :visibility, :status, :followers_count, :backers_count, :project_donates_count, :start_date, :due_date
  attribute :project_relationship, if: :instance_options?

  has_one :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  belongs_to :page_owner, if: :page_relationship?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  def id
    object.id.to_s
  end

  def project_relationship
    {
      invitation_follow_project: !instance_options[:project_relationships].invitation_follow_project[object.id].nil?,
      follow_project: !instance_options[:project_relationships].follow_project[object.id].nil?,
      host_project: !instance_options[:project_relationships].host_project[object.id].nil?,
      invitation_host_project: !instance_options[:project_relationships].invitation_host_project[object.id].nil?,
      backer_project: !instance_options[:project_relationships].backer_project[object.id].nil?,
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
    !instance_options[:project_relationships].nil? && instance_options[:project_relationships].instance_of?(ProjectRelationshipsPresenter)
  end

  def page_relationship?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end
end
