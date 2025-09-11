# frozen_string_literal: true

class EventRelationshipsPresenter
  attr_reader :going_event, :interested_event, :maybe_event, :host_event, :invitation_event, :invitation_host_event

  def initialize(event_ids, current_account_id, **options)
    if event_ids.empty?
      @going_event = {}
      @interested_event = {}
      @maybe_event = {}
      @host_event = {}
      @invitation_event = {}
      @invitation_host_event = {}
      return
    end
    @event_ids = event_ids.map { |a| a.is_a?(Event) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @going_event = cached[:going_event].merge(Event.going_event(@uncached_event_ids, @current_account_id))
    @interested_event = cached[:interested_event].merge(Event.interested_event(@uncached_event_ids, @current_account_id))
    @maybe_event = cached[:maybe_event].merge(Event.maybe_event(@uncached_event_ids, @current_account_id))
    @host_event = cached[:host_event].merge(Event.host_event(@uncached_event_ids, @current_account_id))
    @invitation_event = cached[:invitation_event].merge(Event.invitation_event(@uncached_event_ids, @current_account_id))
    @invitation_host_event = cached[:invitation_host_event].merge(Event.invitation_host_event(@uncached_event_ids, @current_account_id))

    cache_uncached!

    @going_event.merge!(options[:going_event] || {})
    @interested_event.merge!(options[:interested_event] || {})
    @maybe_event.merge!(options[:maybe_event] || {})
    @host_event.merge!(options[:host_event] || {})
    @invitation_event.merge!(options[:invitation_event] || {})
    @invitation_host_event.merge!(options[:invitation_host_event] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      going_event: {},
      interested_event: {},
      maybe_event: {},
      host_event: {},
      invitation_event: {},
      invitation_host_event: {},
    }

    @uncached_event_ids = []

    @event_ids.each do |event_id|
      maps_for_account = Rails.cache.read("event_relationship:#{@current_account_id}:#{event_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_event_ids << event_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_event_ids.each do |event_id|
      maps_for_event = {
        going_event: { event_id => going_event[event_id] },
        interested_event: { event_id => interested_event[event_id] },
        maybe_event: { event_id => maybe_event[event_id] },
        host_event: { event_id => host_event[event_id] },
        invitation_event: { event_id => invitation_event[event_id] },
        invitation_host_event: { event_id => invitation_host_event[event_id] },
      }
      Rails.cache.write("event_relationship:#{@current_account_id}:#{event_id}", maps_for_event, expires_in: 1.day)
    end
  end
end
