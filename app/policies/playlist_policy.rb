# frozen_string_literal: true

class PlaylistPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    if staff? || page_admin? || playlist_owner?
      true
    else
      record.status == 'approved' && !block_page? && !block_account?
    end
  end

  def destroy?
    page_admin? || playlist_owner?
  end

  private

  def playlist_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page_owner&.page_accounts&.where(account_id: current_account.id, role: [:owner, :admin, :moderator])&.exists?
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end

  def block_account?
    current_account.excluded_from_timeline_account_ids.include?(record.account_id)
  end
end
