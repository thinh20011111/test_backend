# frozen_string_literal: true

class REST::Lightweight::RecruitSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :title, :job_description, :company_description, :requirement, :benefits, :work_experience,
             :working_form, :level, :recruitments_count, :gender, :salary_min, :salary_max, :status,
             :due_date, :followers_count, :candidates_count, :visibility, :address, :created_at, :updated_at,
             :recruit_applys_count

  attribute :recruit_relationships, if: :instance_options?
  belongs_to :banner, serializer: REST::Lightweight::MediaAttachmentWithoutStatusSerializer
  belongs_to :page_owner, if: :page_relationship?
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer

  def id
    object.id.to_s
  end

  def recruit_relationships
    status = ''
    if !instance_options[:recruit_relationships].apply_pending[object.id].nil?
      status = 'pending'
    elsif !instance_options[:recruit_relationships].apply_approved[object.id].nil?
      status = 'approved'
    elsif !instance_options[:recruit_relationships].apply_rejected[object.id].nil?
      status = 'rejected'
    end
    {
      host_recruit: !instance_options[:recruit_relationships].host_recruit[object.id].nil?,
      follow_recruit: !instance_options[:recruit_relationships].follow_recruit[object.id].nil?,
      apply_recruit: status,
      invitation_follow_recruit: !instance_options[:recruit_relationships].invitation_follow_recruit[object.id].nil?,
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
    !instance_options[:recruit_relationships].nil? && instance_options[:recruit_relationships].instance_of?(RecruitRelationshipsPresenter)
  end

  def page_relationship?
    !instance_options[:page_relationships].nil? && instance_options[:page_relationships].instance_of?(PageRelationshipsPresenter)
  end
end
