# frozen_string_literal: true

class GroupAccountRelationshipsPresenter
  attr_reader :member_map, :admin_map, :moderator_map

  def initialize(account_ids, group_id, **options)
    @account_ids = account_ids.map { |a| a.is_a?(Group) ? a.id : a.to_i }
    @group_id = group_id

    @member_map = cached[:member_map].merge(Group.account_member_map(@uncached_account_ids, @group_id))
    @admin_map = cached[:admin_map].merge(Group.account_member_map(@uncached_account_ids, @group_id, :admin))
    @moderator_map = cached[:moderator_map].merge(Group.account_member_map(@uncached_account_ids, @group_id, :moderator))

    cache_uncached!

    @member_map.merge!(options[:member_map] || {})
    @admin_map.merge!(options[:admin_map] || {})
    @moderator_map.merge!(options[:moderator_map] || {})


  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      member_map: {},
      admin_map: {},
      moderator_map: {},
    }

    @uncached_account_ids = []

    @account_ids.each do |account_id|
      maps_for_account = Rails.cache.read("group_account_relationship:#{@group_id}:#{account_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_account_ids << account_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_account_ids.each do |account_id|
      maps_for_group = {
        member_map: { account_id => member_map[account_id] },
        admin_map: { account_id => admin_map[account_id] },
        moderator_map: { account_id => moderator_map[account_id] },
      }
      Rails.cache.write("group_account_relationship:#{@group_id}:#{account_id}", maps_for_group, expires_in: 1.day)
    end
  end
end
