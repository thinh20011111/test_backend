# frozen_string_literal: true

module ProjectInteractions
  extend ActiveSupport::Concern

  class_methods do
    def invitation_follow_project(project_ids, account_id)
      follow_mapping(ProjectInvitation.where(project_id: project_ids, target_account_id: account_id, status: :pending), :project_id)
    end

    def follow_project(project_ids, account_id)
      follow_mapping(ProjectFollower.where(project_id: project_ids, account: account_id), :project_id)
    end

    def host_project(project_ids, account_id)
      follow_mapping(ProjectHost.where(project_id: project_ids, account: account_id), :project_id)
    end

    def invitation_host_project(project_ids, account_id)
      follow_mapping(ProjectInvitationHost.where(project_id: project_ids, target_account_id: account_id, status: :pending), :project_id)
    end

    def backer_project(project_ids, account_id)
      follow_mapping(Backer.where(project_id: project_ids, account_id: account_id), :project_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).index_with(true)
    end
  end
end
