# frozen_string_literal: true

class Suggestion
  include Redisable

  def initialize(type, id, remove_redis = true)
    @type = type
    @id   = id
    @remove_redis = remove_redis
  end

  def get(limit, max_id = nil, since_id = nil, min_id = nil, offset = nil, feed_key = '')
    limit    = limit.to_i
    max_id   = max_id.to_i if max_id.present?
    since_id = since_id.to_i if since_id.present?
    min_id   = min_id.to_i if min_id.present?
    offset   = offset.to_i if offset.present?

    from_redis(limit, max_id, since_id, min_id, offset, feed_key)
  end

  protected

  def from_redis(limit, max_id, since_id, min_id, offset, feed_key)
    max_id = '+inf' if max_id.blank?
    # if min_id.blank?
    since_id = '-inf' if since_id.blank?
    if @type == :watch || @type == :moment
      if redisearch.check_redis
        key_type = @type == :watch ? 'watch_feed' : 'moment_feed'
        key_cache = "#{key_type}.#{@id}.#{feed_key}"
        RemoveCacheFeedWorker.new.perform(key_type, @id, feed_key) unless $redisearch.exists?(key_cache)
        used = $redisearch.smembers(key_cache).map(&:to_i)
        cached = redisearch.get_by_limit(key_type, @id, limit) || []
        cached = cached.each do |item|
          item['k'] += item['k'].empty? ? 'cache' : item['k'] + ', cache'
        end

        if cached.present?
          ids = cached.map { |status| { id: status['id'], source: status['k'].empty? ? 'cache' : status['k'] + ', cache' } }
        else
          gorse.call(@id, used, feed_key, @type.to_s)
          cached = redisearch.get_by_limit(key_type, @id, limit).presence || []
          cached = cached.map { |status| { 'id' => status['id'], 'k' => status['k'].empty? ? 'cache' : status['k'] + ', cache' } }
          if cached.empty?
            cached = get_read_status(key_type, limit, used)
          end

          ids = if cached.present?
                  cached.map { |status| { id: status['id'], source: status['k'].empty? ? 'cache' : status['k'] + ', cache' } }
                else
                  []
                end

        end

        $redisearch.sadd?(key_cache, ids.pluck(:id)) if ids.present?
      else
        ids = gorse.recommend_once(@id, limit, @type.to_s)
      end
      UserRedisSearch.update_read_time(key_type, @id, ids.pluck(:id), Time.zone.now.to_i)
      ids
    elsif [:page, :group, :user].include?(@type)
      suggestion_key = "#{@id}:#{@type}"
      recommend = redis.zrange(suggestion_key, 0, limit)
      if recommend.blank?
        gorse.entity_recommend(@id, @type)
        recommend = redis.zrange(suggestion_key, 0, limit) if offset.to_i.zero?
      end
      redis.zrem(suggestion_key, recommend) if recommend.present?
      recommend
    elsif @type == :user_moment
      gorse.fetch_entity("/api/popular/#{@type}?n=#{limit}&offset=#{offset}&user-id=#{@id}").map { |item| item['Id'] }
    else
      timeline = if offset.present?
                   redis.zrevrangebyscore(key, "(#{max_id}", "(#{since_id}", limit: [offset, limit], with_scores: true)
                 else
                   redis.zrevrangebyscore(key, "(#{max_id}", "(#{since_id}", limit: [0, limit], with_scores: true)
                 end
      unhydrated = timeline.map(&:first).map(&:to_i)
      redis.zrem(key, unhydrated) if unhydrated.present? && @remove_redis

      if unhydrated.empty?
        SuggestMoreDataWorker.new.perform(@id, @type, 300)
      end

      case @type
      when :group
        klass = Group
      when :page
        klass = Page
      when :event
        klass = Event
      when :project
        klass = Project
      when :recruit
        klass = Recruit
      when :friendship, :account_moment
        klass = Account
      when :moment, :watch, :livestream, :livestream_game, :livestream_marketplace
        klass = Status
      end

      { data: klass.where(id: unhydrated).order_by_ids(unhydrated, klass).cache_ids, scores: timeline.map(&:last).map(&:to_i) }
    end
  end

  def key
    if @type == :event
      return 'suggestion:event'
    elsif @type == :project
      return 'suggestion:project'
    elsif @type == :recruit
      return 'suggestion:recruit'
    end
    SuggestionManager.instance.key(@type, @id)
  end

  def gorse
    GorseRecommendService
  end

  def redisearch
    UserRedisSearch
  end

  def get_read_status(type, limit, used)
    puts type.inspect
    statuses = redisearch.get_by_limit_include_read(type, @id, 200)
    result = []
    count = 0

    statuses.each do |status|
      unless used.include?(status['id'].to_i)
        status['k'] = status['k'].empty? ? 'read' : status['k'] + ', read'
        result << status
        count += 1
      end

      return result if count == limit
    end

    result
  end
end
