# frozen_string_literal: true

class MusicPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    return false if block_page?
    if record.status == 'approved' && !record.account.suspended?
      true
    else
      music_owner? || page_admin? || music_author?
    end
  end

  def update?
    music_owner? || page_admin?
  end

  def destroy_uploaded_songs?
    music_owner? || page_admin?
  end

  def destroy?
    page_admin?
  end

  private

  def music_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page_owner.page_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

  def music_author?
    record.accounts.where(id: current_account.id).exists?
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end
end
