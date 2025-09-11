# frozen_string_literal: true

module GroupInteractions
  extend ActiveSupport::Concern

  class_methods do

    def member_map(target_group_ids, account_id)
      follow_mapping(GroupAccount.where(group_id: target_group_ids, account_id: account_id), :group_id)
    end

    def admin_map(target_group_ids, account_id)
      follow_mapping(GroupAccount.where(group_id: target_group_ids, account_id: account_id, role: :admin), :group_id)
    end

    def moderator_map(target_group_ids, account_id)
      follow_mapping(GroupAccount.where(group_id: target_group_ids, account_id: account_id, role: :moderator), :group_id)
    end

    def requested_map(target_group_ids, account_id)
      follow_mapping(GroupJoinRequest.where(group_id: target_group_ids, account_id: account_id, status: :pending), :group_id)
    end

    def invited_map(target_group_ids, account_id)
      follow_mapping(GroupInvitation.where(group_id: target_group_ids, target_account_id: account_id, status: :pending), :group_id)
    end

    def follow_map(target_group_ids, account_id)
      follow_mapping(GroupAccount.where(group_id: target_group_ids, account_id: account_id, follow: true), :group_id)
    end

    def pinned?(status)
      group_pinned_statuses.where(group_id: status.group_id, status: status).exists?
    end

    def admin_invitation_map(target_group_ids, account_id)
      follow_mapping(GroupInvitation.where(group_id: target_group_ids, target_account_id: account_id, status: :pending, role: ['admin']), :group_id)
    end

    def moderator_invitation_map(target_group_ids, account_id)
      follow_mapping(GroupInvitation.where(group_id: target_group_ids, target_account_id: account_id, status: :pending, role: ['moderator']), :group_id)
    end

    def owner_map(target_group_ids, account_id)
      follow_mapping(Group.where(id: target_group_ids, account_id: account_id), :id)
    end

    def account_member_map(account_ids, group_id, role = :member)
      follow_mapping(GroupAccount.where(account_id: account_ids, group_id: group_id, role: role), :account_id)
    end

    private

    def follow_mapping(query, field)
      query.pluck(field).each_with_object({}) { |id, mapping| mapping[id] = true }
    end

  end

  def accounts_for_local_distribution
    accounts.local
      .joins(:user)
      .where('users.current_sign_in_at > ?', User::ACTIVE_DURATION.ago)
      .where('users.id NOT IN (SELECT thing_id FROM settings WHERE thing_type = \'User\' AND var = \'group_in_home_feed\' AND value = \'--- false
\')')
  end

end
