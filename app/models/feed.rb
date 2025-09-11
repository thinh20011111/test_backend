# frozen_string_literal: true

class Feed
  include Redisable

  def initialize(type, id, remove_redis = true)
    @type = type
    @id   = id
    @remove_redis = remove_redis
  end

  def get(limit, max_id = nil, since_id = nil, min_id = nil, feed_key = nil)
    limit    = limit.to_i
    max_id   = max_id.to_i if max_id.present?
    since_id = since_id.to_i if since_id.present?
    min_id   = min_id.to_i if min_id.present?

    from_redis(limit, max_id, since_id, min_id, feed_key)
  end

  protected

  def from_redis(limit, max_id, since_id, min_id, feed_key)
    max_id = '+inf' if max_id.blank?
    since_id = '-inf' if since_id.blank?
    if @type == :home
      if redisearch.check_redis
        key_cache = "feed.#{@id}.#{feed_key}"
        RemoveCacheFeedWorker.perform_async('feed', @id, feed_key) unless $redisearch.exists?(key_cache)
        used = $redisearch.smembers(key_cache).map(&:to_i)
        cached = redisearch.get_by_limit('feed', @id, limit) || []
        if cached.present?
          ids = cached.map { |status| { id: status['id'], source: status['k'].empty? ? 'cache' : status['k'] + ', cache' } }
        else
          gorse.call(@id, used, feed_key)
          cached = redisearch.get_by_limit('feed', @id, limit).presence || []

          cached = cached.map { |status| { 'id' => status['id'], 'k' => status['k'].empty? ? 'cache' : status['k'] + ', cache' } }

          if cached.empty?
            cached = get_read_status('feed', limit, used)
          end
          ids = if cached.present?
                  cached.map { |status| { id: status['id'], source: status['k'].empty? ? 'cache' : status['k'] } }
                else
                  []
                end

        end
        $redisearch.sadd?(key_cache, ids.pluck(:id)) if ids.present?
      else
        ids = gorse.recommend_once(@id, limit)
      end
      UserRedisSearch.update_read_time('feed', @id, ids.pluck(:id), Time.zone.now.to_i)
      ttl = $redisearch.ttl(key_cache)
      $redisearch.expire(key_cache, 3600) if ttl == -1
      ids
    elsif @type == :group
      key_group = 'group_feed'
      key_cache = "#{key_group}.#{@id}.#{feed_key}"
      RemoveCacheFeedWorker.new.perform(key_group, @id, feed_key) unless $redisearch.exists?(key_cache)
      used = $redisearch.smembers(key_cache).map(&:to_i)
      cached = redisearch.get_by_limit(key_group, @id, limit).presence || get_read_status('group_feed', limit, used)
      ids = cached.present? ? cached.map { |status| status['id'].to_i } : []
      $redisearch.sadd?(key_cache, ids) if ids.present?
      UserRedisSearch.update_read_time(key_group, @id, ids, Time.zone.now.to_i)
      ttl = $redisearch.ttl(key_cache)
      $redisearch.expire(key_cache, 1800) if ttl == -1
      ids
    else
      timeline = redis.zrevrangebyscore(key, "(#{max_id}", "(#{since_id}", limit: [0, limit], with_scores: true)
      unhydrated = timeline.map(&:first).map(&:to_i)
      redis.zrem(key, unhydrated) if unhydrated.present? && @remove_redis
      statuses = Status.unscoped.kept.where(id: unhydrated).order_by_ids(unhydrated).cache_ids
      redis.zrem(key, unhydrated - statuses.pluck(:id)) if unhydrated.count != statuses.pluck(:id).count
      ttl = $redisearch.ttl(key_cache)
      $redisearch.expire(key_cache, 1800) if ttl == -1
      { statuses: statuses, scores: timeline.map(&:last).map(&:to_i) }
    end
  end

  def get_by_redis_key(keys)
    max_id = '+inf'
    since_id = '-inf'
    unhydrated = []
    keys.compact.each do |key|
      timeline = redis.zrevrangebyscore(key, "(#{max_id}", "(#{since_id}", limit: [0, 1], with_scores: true)

      next if timeline.empty?
      unhydrated = timeline.map(&:first).map(&:to_i)
      redis.zrem(key, unhydrated)
      break
    end
    unhydrated
  end

  def key
    FeedManager.instance.key(@type, @id)
  end

  def gorse
    GorseRecommendService
  end

  def redisearch
    UserRedisSearch
  end

  def get_read_status(type, limit, used)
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
