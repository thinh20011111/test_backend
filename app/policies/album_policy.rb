# frozen_string_literal: true

class AlbumPolicy < ApplicationPolicy
  def initialize(current_account, record, preloaded_relations = {})
    super(current_account, record)

    @preloaded_relations = preloaded_relations
  end

  def index?
    staff?
  end

  def update?
    owned? || page_admin? || group_admin?
  end

  def show?
    return false if author.suspended?

    if private?
      owned?
    else
      current_account.nil? || (!author_blocking? && !author_blocking_domain?)
    end
  end

  private

  def owned?
    author.id == current_account&.id
  end

  def page_admin?
    return false if record.page_id.nil?
    record.page.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
  end

  def group_admin?
    return false if record.group_id.nil?
    record.group.group_accounts.where(account: current_account, role: [:admin, :moderator]).exists?
  end

  def private?
    record.private_visibility?
  end

  def author_blocking_domain?
    return false if current_account.nil? || current_account.domain.nil?

    author.domain_blocking?(current_account.domain)
  end

  def author_blocking?
    return false if current_account.nil?

    @preloaded_relations[:blocked_by] ? @preloaded_relations[:blocked_by][author.id] : author.blocking?(current_account)
  end

  def author
    record.account
  end
end
