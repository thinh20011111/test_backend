# frozen_string_literal: true

class MediaAttachmentPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    owner?
  end

  def destroy?
    page_admin? || owner? || group_admin_or_moderator? && !%w(group_banner account_avatar account_banner page_avatar page_banner).include?(record.status_media.post_type)
  end

  private

  def owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.status_media.page&.page_accounts&.where(account_id: current_account.id, role: [:admin, :moderator, :owner])&.exists?
  end

  def group_admin_or_moderator?
    record.status_media&.group&.group_accounts&.where(account_id: current_account.id, role: [:moderator, :admin])&.exists?
  end
end
