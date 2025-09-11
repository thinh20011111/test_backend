# frozen_string_literal: true

module CacheConcern
  extend ActiveSupport::Concern

  def render_with_cache(**options)
    raise ArgumentError, 'only JSON render calls are supported' unless options.key?(:json) || block_given?

    key        = options.delete(:key) || [[params[:controller], params[:action]].join('/'), options[:json].respond_to?(:cache_key) ? options[:json].cache_key : nil, options[:fields].nil? ? nil : options[:fields].join(',')].compact.join(':')
    expires_in = options.delete(:expires_in) || 3.minutes
    body       = Rails.cache.read(key, raw: true)

    if body
      render(options.except(:json, :serializer, :each_serializer, :adapter, :fields).merge(json: body))
    else
      if block_given?
        options[:json] = yield
      elsif options[:json].is_a?(Symbol)
        options[:json] = send(options[:json])
      end

      render(options)
      Rails.cache.write(key, response.body, expires_in: expires_in, raw: true)
    end
  end

  def set_cache_headers
    response.headers['Vary'] = public_fetch_mode? ? 'Accept' : 'Accept, Signature'
  end

  def cache_collection(raw, klass, with_includes = nil)
    return raw unless klass.respond_to?(:with_includes)

    raw = raw.cache_ids.to_a if raw.is_a?(ActiveRecord::Relation)
    return [] if raw.empty?

    # cached_keys_with_value = Rails.cache.read_multi(*raw).transform_keys(&:id)
    cached_keys_with_value = {}

    raw.each do |item|
      cached_value = Rails.cache.read(item)
      if cached_value
        cached_keys_with_value[item.id] = cached_value
      end
    end

    uncached_ids = raw.map(&:id) - cached_keys_with_value.keys

    klass.reload_stale_associations!(cached_keys_with_value.values) if klass.respond_to?(:reload_stale_associations!) && with_includes.nil?

    unless uncached_ids.empty?

      uncached = if with_includes

                   klass.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.includes(with_includes)&.index_by(&:id)
                 elsif klass.method_defined? :kept
                   klass.unscoped.kept.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.with_includes&.index_by(&:id)
                 else
                   klass.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.with_includes&.index_by(&:id)
                 end

      items_to_cache = {}
      uncached.each_value do |item|
        items_to_cache[item] = item
      end
      Rails.cache.write_multi(items_to_cache)
    end

    raw.filter_map { |item| cached_keys_with_value[item.id] || uncached[item.id] }
  rescue StandardError => e
    ids = raw.map(&:id)
    if klass.method_defined? :kept
      klass.unscoped.kept.where(id: ids)&.order_by_ids(ids, klass)&.with_includes
    else
      klass.where(id: ids)&.order_by_ids(ids, klass)&.with_includes
    end
  end

  def cache_collection_post(raw, klass, with_includes = nil, type = nil, user_id = nil)
    # return raw unless klass.respond_to?(:with_includes)
    raw = raw.cache_ids.to_a if raw.is_a?(ActiveRecord::Relation)
    return [] if raw.empty?
    raw.map!(&:to_i) if raw.is_a?(Array)
    # cached_keys_with_value = Rails.cache.read_multi(*raw).transform_keys(&:id)
    cached_keys_with_value = {}
    cache_key = if type == 'user'
                  'users'
                elsif type == 'group'
                  'groups'
                elsif type == 'page'
                  'pages'
                else
                  'statuses'
                end
    raw.each do |item|
      begin
        cached_value = Rails.cache.read("#{cache_key}/#{item}")
      rescue StandardError
        cached_value = nil
      end
      if cached_value
        cached_keys_with_value[item] = cached_value
      end
    end
    uncached_ids = raw - cached_keys_with_value.keys
    # klass.reload_stale_associations!(cached_keys_with_value.values) if klass.respond_to?(:reload_stale_associations!) && with_includes.nil?
    unless uncached_ids.empty?

      uncached = if with_includes
                   klass.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.includes(with_includes)&.index_by(&:id)
                 elsif klass.singleton_class.method_defined? :kept
                   klass.unscoped.kept.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.with_includes&.index_by(&:id)
                 else
                   klass.where(id: uncached_ids)&.order_by_ids(uncached_ids, klass)&.with_includes&.index_by(&:id)
                 end
      items_to_cache = {}
      uncached.each do |id, item|
        items_to_cache["#{cache_key}/#{id}"] = item
      end
      if uncached.keys.size != uncached_ids.size && type.present?
        diff = uncached_ids - uncached.keys
        if %w(feed watch_feed moment_feed group_feed).include?(type)
          UserRedisSearch.remove(type, user_id, diff)
        else
          $redis.zrem("#{user_id}:#{type}", diff)
        end
      end
      Rails.cache.write_multi(items_to_cache, expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
    end
    raw.filter_map { |item| cached_keys_with_value[item] || uncached[item] }
  rescue StandardError
    klass.unscoped.kept.where(id: raw).with_includes.to_a
  end

  def cache_collection_paginated_by_id(raw, klass, limit, options, includes = nil)
    # return [] if raw.empty?

    cache_collection raw.cache_ids.to_a_paginated_by_id(limit, options), klass, includes
  end

  def cache_collection_paginated_by_backdated_time(raw, klass, limit, options)
    # return [] if raw.empty?
    cache_collection raw.cache_ids.to_a_paginated_by_backdated_time(limit, options), klass
  end
end
