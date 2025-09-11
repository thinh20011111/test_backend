# frozen_string_literal: true

class GroupRelationshipsPresenter
  attr_reader :member_map, :admin_map, :moderator_map, :requested_map, :invited_map, :follow_map, :admin_invitation_map, :moderator_invitation_map, :owner_map

  def initialize(group_ids, current_account_id, **options)
    if group_ids.empty?
      @member_map = {}
      @admin_map = {}
      @requested_map = {}
      @invited_map = {}
      @follow_map = {}
      @admin_invitation_map = {}
      @moderator_invitation_map = {}
      @owner_map = {}
      @moderator_map = {}
      return
    end

    @group_ids = group_ids.map { |a| a.is_a?(Group) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @member_map = cached[:member_map].merge(Group.member_map(@uncached_group_ids, @current_account_id))
    @admin_map = cached[:admin_map].merge(Group.admin_map(@uncached_group_ids, @current_account_id))
    @moderator_map = cached[:moderator_map].merge(Group.moderator_map(@uncached_group_ids, @current_account_id))
    @requested_map = cached[:requested_map].merge(Group.requested_map(@uncached_group_ids, @current_account_id))
    @invited_map = cached[:invited_map].merge(Group.invited_map(@uncached_group_ids, @current_account_id))
    @follow_map = cached[:follow_map].merge(Group.follow_map(@uncached_group_ids, @current_account_id))
    @admin_invitation_map = cached[:admin_invitation_map].merge(Group.admin_invitation_map(@uncached_group_ids, @current_account_id))
    @moderator_invitation_map = cached[:moderator_invitation_map].merge(Group.moderator_invitation_map(@uncached_group_ids, @current_account_id))
    @owner_map = cached[:owner_map].merge(Group.owner_map(@uncached_group_ids, @current_account_id))

    cache_uncached!

    @member_map.merge!(options[:member_map] || {})
    @admin_map.merge!(options[:admin_map] || {})
    @moderator_map.merge!(options[:moderator_map] || {})
    @requested_map.merge!(options[:requested_map] || {})
    @invited_map.merge!(options[:invited_map] || {})
    @follow_map.merge!(options[:follow_map] || {})
    @admin_invitation_map.merge!(options[:admin_invitation_map] || {})
    @moderator_invitation_map.merge!(options[:moderator_invitation_map] || {})
    @owner_map.merge!(options[:owner_map] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      member_map: {},
      admin_map: {},
      moderator_map: {},
      requested_map: {},
      invited_map: {},
      follow_map: {},
      admin_invitation_map: {},
      moderator_invitation_map: {},
      owner_map: {},
    }

    @uncached_group_ids = []

    @group_ids.each do |group_id|
      maps_for_account = Rails.cache.read("group_relationship:#{@current_account_id}:#{group_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_group_ids << group_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_group_ids.each do |group_id|
      maps_for_group = {
        member_map: { group_id => member_map[group_id] },
        admin_map: { group_id => admin_map[group_id] },
        moderator_map: { group_id => moderator_map[group_id] },
        requested_map: { group_id => requested_map[group_id] },
        invited_map: { group_id => invited_map[group_id] },
        follow_map: { group_id => follow_map[group_id] },
        admin_invitation_map: { group_id => admin_invitation_map[group_id] },
        moderator_invitation_map: { group_id => moderator_invitation_map[group_id] },
        owner_map: { group_id => owner_map[group_id] },
      }
      Rails.cache.write("group_relationship:#{@current_account_id}:#{group_id}", maps_for_group, expires_in: 1.day)
    end
  end
end
