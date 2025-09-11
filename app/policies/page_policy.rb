# frozen_string_literal: true

class PagePolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    owner_or_admin? || staff?
  end

  def page_admin_or_staff?
    page_admin? || staff?
  end

  def destroy?
    page_admin?
  end

  def page_admin?
    record.page_accounts.where(account_id: current_account.id, role: [:owner, :admin, :moderator, :owner]).exists?
  end

  def page_account?
    record.page_accounts.where(account_id: current_account.id).exists?
  end

  def publish?
    ((record.is_published && !%w(wait_close closed locked).include?(record.status)) || page_admin?) && !page_block? && !block_page?
  end

  def admin?
    record.page_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

  def owner?
    record.page_accounts.where(account_id: current_account.id, role: :owner).exists?
  end

  def owner_or_admin?
    record.page_accounts.where(account_id: current_account.id, role: [:owner, :admin]).exists?
  end

  def can_crate_object?
    !%w(pending locked wait_close closed).include?(record.status)
  end

  private

  def page_owner?
    record.account_id == current_account.id
  end

  def page_block?
    record.page_blocks.where(target_account_id: current_account.id).exists?
  end

  def block_page?
    current_account.block_pages.where(page_id: record.id).exists?
  end
end
