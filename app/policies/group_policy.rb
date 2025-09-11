# frozen_string_literal: true

class GroupPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    if staff?
      true
    else
      check_archive!
      is_group_admin_or_moderator?
    end
  end

  def destroy?
    if staff?
      true
    else
      check_archive!
      is_group_admin?
    end
  end

  def is_group_admin_or_moderator_and_active?
    is_group_admin_or_moderator? && is_locked?
  end

  def is_locked?
    # locked by report
    !(record.status == 'locked')
  end

  def approve_status?
    check_archive!
    is_group_admin_or_moderator_and_active?
  end

  def destroy_status?
    check_archive!
    staff? || is_group_admin_or_moderator?
  end

  def join?
    check_archive!
    raise Mastodon::ValidationError, 'Account is already a member of this group.' if is_member?
    raise Mastodon::ValidationError, 'Account is removed from this group.' if is_removed?

    is_locked?
  end

  def leave?
    check_archive!
    raise Mastodon::ValidationError, 'Group member account not found.' unless is_member?

    is_account_the_only_admin = (is_group_admin? and record.group_accounts.where(role: :admin).count == 1)
    raise Mastodon::ValidationError, 'This is the last admin of this group.' if is_account_the_only_admin

    true
  end

  def update_account?
    is_group_admin_or_moderator?
  end

  def show_removed_accounts?
    is_group_admin_or_moderator?
  end

  def create_removed_account?
    is_group_admin_or_moderator?
  end

  def destroy_removed_account?
    is_group_admin_or_moderator?
  end

  def allow_if_is_group_admin_or_moderator?
    staff? || is_group_admin_or_moderator?
  end

  def show?
    if allow_if_is_group_admin_or_moderator?
      true
    else
      !is_removed? && !record.account.suspended?
    end
  end

  def is_member?
    record.group_accounts.where(account_id: current_account.id).exists?
  end

  private

  def is_removed?
    record.group_removed_accounts.where(account_id: current_account.id).exists?
  end

  def is_group_admin?
    record.group_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

  def is_group_admin_or_moderator?
    record.group_accounts.where(account_id: current_account.id, role: [:moderator, :admin]).exists?
  end

  def check_archive!
    raise Mastodon::ValidationError, 'This group has been archived.' if record.is_archived
    true
  end
end
