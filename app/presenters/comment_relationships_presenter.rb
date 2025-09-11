# frozen_string_literal: true

class CommentRelationshipsPresenter
  attr_reader :reactions_map

  def initialize(comment_ids, current_account_id = nil, **options)
    @comment_ids = comment_ids.map { |a| a.is_a?(Comment) ? a.id : a.to_i }
    @current_account_id = current_account_id

    @reactions_map = cached[:reactions_map].merge(Comment.reactions_map(@uncached_comment_ids, current_account_id))

    cache_uncached!

    @reactions_map.merge!(options[:reactions_map] || {})
  end

  def cached
    return @cached if defined?(@cached)

    @cached = {
      reactions_map: {},
    }

    @uncached_comment_ids = []

    @comment_ids.each do |comment_id|
      maps_for_account = Rails.cache.read("comment_relationship:#{@current_account_id}:#{comment_id}")
      if maps_for_account.is_a?(Hash)
        @cached.deep_merge!(maps_for_account)
      else
        @uncached_comment_ids << comment_id
      end
    end

    @cached
  end

  def cache_uncached!
    @uncached_comment_ids.each do |comment_id|
      maps_for_comment = {
        reactions_map: { comment_id => reactions_map[comment_id] },
      }
      Rails.cache.write("comment_relationship:#{@current_account_id}:#{comment_id}", maps_for_comment, expires_in: 1.day)
    end
  end
end
