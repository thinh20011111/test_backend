# frozen_string_literal: true

class StatusPinPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    staff? || owned? || owner_parent_comment? || group_admin? || page_admin?
  end

  def owner_parent_comment?
    return false unless record.status.reply?
    record.status.thread&.account_id == current_account&.id || record.status.thread&.thread&.account_id == current_account&.id
  end

  def group_admin?
    return false if record.status.group_id.nil?
    record.status.group&.group_accounts&.where(account: current_account, role: [:admin, :moderator])&.exists?
  end

  def page_admin?
    return false if record.status.page_id.nil?
    record.status.page&.page_accounts&.where(account: current_account, role: [:admin, :moderator, :owner])&.exists?
  end

  private

  def owned?
    record.status.account_id == current_account&.id || record.status.target_account_id == current_account&.id
  end
end
