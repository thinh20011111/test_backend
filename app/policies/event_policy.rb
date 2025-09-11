# frozen_string_literal: true

class EventPolicy < ApplicationPolicy
  def initialize(current_account, record, preloaded_relations = {})
    super(current_account, record)

    @preloaded_relations = preloaded_relations
  end

  def index?
    true
  end

  def show?
    return true if event_owner? || page_admin?
    return false if (record.page_owner_id.present? && block_page?) || (record.page_owner_id.nil? && block_account?)
    return true if event_invitation_host? || event_invitation? || event_account?
    if private?
      false
    elsif record.account.suspended?
      false
    elsif friend?
      current_account.friends?(record.account_id)
    else
      current_account.nil? || (!author_blocking? && !author_blocking_domain?)
    end
  end

  def create?
    true
  end

  def update?
    if record.page_owner_id.nil?
      event_owner? || event_host?
    else
      page_admin? || event_host?
    end
  end

  def destroy?
    event_owner?
  end

  private

  def private?
    record.private_visibility?
  end

  def friend?
    record.friend_visibility?
  end

  def event_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    return false if record.page_owner.nil?
    record.page_owner.page_accounts.where(account_id: current_account.id, role: [:owner, :admin, :moderator, :owner]).exists?
  end

  def event_invitation?
    record.event_invitations.where(target_account_id: current_account.id).exists?
  end

  def event_host?
    record.event_hosts.where(account_id: current_account.id).exists?
  end

  def event_invitation_host?
    record.event_invitation_hosts.where(target_account_id: current_account.id).exists?
  end

  def event_account?
    record.event_accounts.where(account_id: current_account.id).exists?
  end

  def author_blocking?
    return false if current_account.nil?

    @preloaded_relations[:blocked_by] ? @preloaded_relations[:blocked_by][author.id] : author.blocking?(current_account)
  end

  def author_blocking_domain?
    return false if current_account.nil? || current_account.domain.nil?

    author.domain_blocking?(current_account.domain)
  end

  def author
    record.account
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end

  def block_account?
    current_account.excluded_from_timeline_account_ids.include?(record.account_id)
  end
end
