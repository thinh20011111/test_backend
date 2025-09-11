# frozen_string_literal: true

class StatusPolicy < ApplicationPolicy
  def initialize(current_account, record, preloaded_relations = {})
    super(current_account, record)

    @preloaded_relations = preloaded_relations
  end

  def index?
    staff?
  end

  def show?
    return true if staff?
    return false if ScheduledStatus.where(status_id: record.id).exists?
    if record.group_id
      return true if record.group.group_accounts.where(account_id: current_account.id, role: [:admin, :moderator]).exists?
      return true if record.in_reply_to_id && record.group.group_accounts.where(account_id: record.account_id, role: [:admin, :moderator]).exists?
    end
    return true if record.event_id && (record.event.event_hosts.where(account_id: current_account.id).exists? || record.event.account_id == current_account.id)
    return false if record.page_owner_id.nil? && (author_blocking? || blocking_author? || author.suspended? || author.locked?)
    return false if record.page_id && %w(wait_close closed).include?(record.page.status)
    return true if record.page_id && !%w(wait_close closed).include?(record.page.status)
    return false if record.group_id && record.group.is_private && record.group.group_accounts.where(account_id: current_account.id).blank?
    if record.post_category_id == 1 || (record.pending_visibility? && record.group.is_private && record.group.group_accounts.where(account_id: current_account.id, role: %w(admin moderator)).blank?)
      raise ActiveRecord::RecordNotFound
    end
    if requires_mention?
      owned? || mention_exists?
    elsif private?
      owned?
    elsif friend?
      current_account.friends?(record.account_id) || owned?
    else
      current_account.nil? || (!author_blocking? && !author_blocking_domain?)
    end
  end

  def reblog?
    !requires_mention? && (!private? || owned?) && show? && !blocking_author?
  end

  def favourite?
    return false if record.group_id && (blocking_author? || author_blocking?)
    return false if record.page_id && record.page.status.to_s != 'active'
    show? && (record.page_owner_id.present? || !blocking_author?)
  end

  def destroy?
    (staff? || owned? || owner_parent_comment? || group_admin? || event_host? || page_admin?) && !%w(group_banner account_avatar account_banner page_avatar page_banner).include?(record.post_type)
  end

  alias unreblog? destroy?

  def update?
    staff? || owned? || page_admin?
  end

  def report_status?
    !owned?
  end

  def mention?
    mention_exists? || status_tags_exists?
  end

  private

  def requires_mention?
    record.direct_visibility? || record.limited_visibility?
  end

  def owned?
    author.id == current_account&.id || record.target_account_id == current_account&.id
  end

  def owner_parent_comment?
    return false unless record.reply?
    record.thread&.account_id == current_account&.id || record.thread&.thread&.account_id == current_account&.id
  end

  def group_admin?
    return false if record.group_id.nil?
    record.group.group_accounts.where(account: current_account, role: [:admin, :moderator]).exists?
  end

  def event_host?
    return false if record.event_id.nil?
    record.event.event_hosts.where(account: current_account).exists?
  end

  def page_admin?
    return false if record.page_id.nil?
    record.page.page_accounts.where(account: current_account, role: [:owner, :admin, :moderator]).exists?
  end

  def private?
    record.private_visibility?
  end

  def friend?
    record.friend_visibility?
  end

  def mention_exists?
    return false if current_account.nil?

    if record.mentions.loaded?
      record.mentions.any? { |mention| mention.account_id == current_account.id }
    else
      record.mentions.where(account: current_account).exists?
    end
  end

  def status_tags_exists?
    return false if current_account.nil?

    if record.status_tags.loaded?
      record.status_tags.any? { |mention| mention.account_id == current_account.id }
    else
      record.status_tags.where(entity: current_account).exists?
    end
  end

  def author_blocking_domain?
    return false if current_account.nil? || current_account.domain.nil?

    author.domain_blocking?(current_account.domain)
  end

  def blocking_author?
    return false if current_account.nil?

    @preloaded_relations[:blocking] ? @preloaded_relations[:blocking][author.id] : current_account.blocking?(author)
  end

  def author_blocking?
    return false if current_account.nil?

    @preloaded_relations[:blocked_by] ? @preloaded_relations[:blocked_by][author.id] : author.blocking?(current_account)
  end

  def following_author?
    return false if current_account.nil?

    @preloaded_relations[:following] ? @preloaded_relations[:following][author.id] : current_account.following?(author)
  end

  def author
    record.account
  end
end
