# frozen_string_literal: true

class RecruitPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    return true if update?
    return false if (record.page_owner_id.present? && block_page?) || (record.page_owner_id.nil? && block_account?)
    %w(active suggestion).include?(record.status) && !record.account.suspended?
  end

  def update?
    if record.page_owner_id.nil?
      recruit_owner?
    else
      page_admin?
    end
  end

  def destroy?
    recruit_owner?
  end

  private

  def recruit_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page_owner.page_accounts.where(account_id: current_account.id, role: [:owner, :admin, :moderator]).exists?
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end

  def block_account?
    current_account.excluded_from_timeline_account_ids.include?(record.account_id)
  end
end
