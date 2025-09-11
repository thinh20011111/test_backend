# frozen_string_literal: true

class RecruitRelationshipsPresenter
  attr_reader :follow_recruit, :host_recruit, :apply_pending, :apply_approved, :apply_rejected, :invitation_follow_recruit

  def initialize(recruit_ids, current_account_id, **options)
    if recruit_ids.empty?
      @follow_recruit = {}
      @host_recruit = {}
      @apply_pending = {}
      @apply_approved = {}
      @apply_rejected = {}
      @invitation_follow_recruit = {}
      return
    end
    @recruit_ids = recruit_ids.map { |a| a.is_a?(Recruit) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @follow_recruit = cached[:follow_recruit].merge(Recruit.follow_recruit(@uncached_recruit_ids, @current_account_id))
    @host_recruit = cached[:host_recruit].merge(Recruit.host_recruit(@uncached_recruit_ids, @current_account_id))

    @apply_pending = cached[:apply_pending].merge(Recruit.apply_pending(@uncached_recruit_ids, @current_account_id))
    @apply_approved = cached[:apply_approved].merge(Recruit.apply_approved(@uncached_recruit_ids, @current_account_id))
    @apply_rejected = cached[:apply_rejected].merge(Recruit.apply_rejected(@uncached_recruit_ids, @current_account_id))
    @invitation_follow_recruit = cached[:invitation_follow_recruit].merge(Recruit.invitation_follow_recruit(@uncached_recruit_ids, @current_account_id))

    cache_uncached!

    @follow_recruit.merge!(options[:follow_recruit] || {})
    @host_recruit.merge!(options[:host_recruit] || {})
    @apply_pending.merge!(options[:apply_pending] || {})
    @apply_approved.merge!(options[:apply_approved] || {})
    @apply_rejected.merge!(options[:apply_rejected] || {})
    @invitation_follow_recruit.merge!(options[:invitation_follow_recruit] || {})
  end

  private

  def cached
    return @cached if defined?(@cached)

    @cached = {
      follow_recruit: {},
      host_recruit: {},
      apply_pending: {},
      apply_approved: {},
      apply_rejected: {},
      invitation_follow_recruit: {},
    }

    @uncached_recruit_ids = []

    @recruit_ids.each do |recruit_id|
      maps_for_account = Rails.cache.read("recruit_relationships:#{@current_account_id}:#{recruit_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_recruit_ids << recruit_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_recruit_ids.each do |recruit_id|
      maps_for_recruit = {
        follow_recruit: { recruit_id => follow_recruit[recruit_id] },
        host_recruit: { recruit_id => host_recruit[recruit_id] },
        apply_pending: { recruit_id => apply_pending[recruit_id] },
        apply_approved: { recruit_id => apply_approved[recruit_id] },
        apply_rejected: { recruit_id => apply_rejected[recruit_id] },
        invitation_follow_recruit: { recruit_id => invitation_follow_recruit[recruit_id] },
      }
      Rails.cache.write("recruit_relationships:#{@current_account_id}:#{recruit_id}", maps_for_recruit, expires_in: 1.day)
    end
  end
end
