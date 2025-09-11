# frozen_string_literal: true

class StatusRelationshipsPresenter
  attr_reader :reblogs_map, :favourites_map, :mutes_map, :pins_map,
              :bookmarks_map, :reactions_map, :notifications_map

  def initialize(status_ids, current_account_id = nil, **options)

    @status_ids = status_ids.map { |a| a.is_a?(Status) ? a.id : a.to_i }
    @current_account_id = current_account_id
    
    @reblogs_map     = cached[:reblogs_map].merge(Status.reblogs_map(@uncached_status_ids, current_account_id))
    @favourites_map  = Status.favourites_map(status_ids, current_account_id)
    @reactions_map = Status.reactions_map(status_ids, current_account_id)
    @bookmarks_map   = cached[:bookmarks_map].merge(Status.bookmarks_map(@uncached_status_ids, current_account_id))
    @mutes_map       = cached[:mutes_map].merge(Status.mutes_map(@uncached_status_ids, current_account_id))
    @pins_map        = cached[:pins_map].merge(Status.pins_map(@uncached_status_ids, current_account_id))
    @notifications_map = cached[:notifications_map].merge(Status.notifications_map(@uncached_status_ids, current_account_id))

    cache_uncached!

    @reblogs_map.merge!(options[:reblogs_map] || {})
    @favourites_map.merge!(options[:favourites_map] || {})
    @reactions_map.merge!(options[:reactions_map] || {})
    @bookmarks_map.merge!(options[:bookmarks_map] || {})
    @mutes_map.merge!(options[:mutes_map] || {})
    @pins_map.merge!(options[:pins_map] || {})
    @notifications_map.merge!(options[:notifications_map] || {})

   
  end

  def cached
    return @cached if defined?(@cached)

    @cached = {
      reblogs_map: {},
      bookmarks_map: {},
      mutes_map: {},
      pins_map: {},
      notifications_map: {},
    }

    @uncached_status_ids = []

    @status_ids.each do |status_id|
      maps_for_account = Rails.cache.read("status_relationship:#{@current_account_id}:#{status_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_status_ids << status_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_status_ids.each do |status_id|
      maps_for_status = {
        reblogs_map: { status_id => reblogs_map[status_id] },
        bookmarks_map: { status_id => bookmarks_map[status_id] },
        mutes_map: { status_id => mutes_map[status_id] },
        pins_map: { status_id => pins_map[status_id] },
        notifications_map: { status_id => notifications_map[status_id] },
      }
      Rails.cache.write("status_relationship:#{@current_account_id}:#{status_id}", maps_for_status, expires_in: 2.hours)
    end
  end
end
