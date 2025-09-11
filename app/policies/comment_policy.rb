# frozen_string_literal: true

class CommentPolicy < ApplicationPolicy
  def initialize(current_account, record, preloaded_relations = {})
    super(current_account, record)

    @preloaded_relations = preloaded_relations
  end

  def index?
    staff?
  end

  def update?
    owned? || page_owner?
  end

  def destroy?
    return true if owned? || page_owner?
    thread = record.thread
    if thread.present?
      return true if thread.account_id == current_account.id
      return true if thread.page && thread.page.page.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
    end
    status = record.status

    if status.page_owner_id.nil?
      return true if status.account_id == current_account.id
    elsif record.page_owner && record.page_owner.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
      return true
    end

    if status.page_id
      status.page.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
    elsif status.group_id
      status.group.group_accounts.where(account_id: record.account_id, role: [:admin, :moderator])
    elsif status.event_id

      if status.event.page_owner_id
        status.event.page_owner.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
      else
        status.event.event_hosts.where(account_id: current_account.id).exists?
      end
    elsif status.project_id
      if status.project.page_owner_id
        status.project.page_owner.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
      else
        status.project.project_hosts.where(account_id: current_account.id).exists?
      end
    end
  end

  def show?
    return false if record.page_owner_id.nil? && (author_blocking? || blocking_author? || record.account.suspended?)
    return false if record.page_owner_id && block_page?
    true
  end

  private

  def blocking_author?
    return false if current_account.nil?

    @preloaded_relations[:blocking] ? @preloaded_relations[:blocking][record.account.id] : current_account.blocking?(record.account)
  end

  def author_blocking?
    return false if current_account.nil?

    @preloaded_relations[:blocked_by] ? @preloaded_relations[:blocked_by][record.account.id] : record.account.blocking?(current_account)
  end

  def block_page?
    current_account.excluded_from_timeline_page_ids.include?(record.page_owner_id)
  end

  def owned?
    record.account.id == current_account&.id
  end

  def page_owner?
    return false if record.page_owner_id.nil?
    record.page_owner.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
  end
end
