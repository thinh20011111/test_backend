# frozen_string_literal: true

class ProjectPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    return true if staff? || page_admin?
    return true if record.status != 'pending' && record.status != 'rejected' && project_backer?
    return false if (record.page_owner_id.present? && block_page?) || (record.page_owner_id.nil? && block_account?)
    (record.status == 'approved' && !record.account.suspended? && (record.visibility == 'public' || record.visibility == 'friend' && current_account.friends?(record.account_id))) || update? || project_invitation_host?
  end

  def update?
    if record.page_owner_id.nil?
      project_owner? || project_host?
    else
      page_admin? || project_host?
    end
  end

  def destroy?
    project_owner?
  end

  private

  def project_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page_owner&.page_accounts&.where(account_id: current_account.id, role: [:owner, :admin, :moderator])&.exists?
  end

  def project_host?
    record.project_hosts.where(account_id: current_account.id).exists?
  end

  def project_invitation_host?
    record.status != 'locked' && record.project_invitation_hosts.where(target_account_id: current_account.id, status: [:pending, :approved]).exists?
  end

  def project_backer?
    record.backers.where(account_id: current_account.id).exists?
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end

  def block_account?
    current_account.excluded_from_timeline_account_ids.include?(record.account_id)
  end
end
