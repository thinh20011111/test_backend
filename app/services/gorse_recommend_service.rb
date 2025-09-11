# frozen_string_literal: true

class GorseRecommendService < BaseService
  class << self
    def call(user_id, used, key, type = 'default')
      set_initial(user_id)
      category = if type == 'default'
                   'feed'
                 elsif type == 'watch'
                   'watch_feed'
                 elsif type == 'moment'
                   'moment_feed'
                 end
      UserRedisSearch.create_index(category, user_id)
      recommend = []
      key_name = "#{user_id}_gorse_#{key}"
      value = $redisearch.get(key_name)

      if value.nil?
        recommend_type = 0
        $redisearch.set(key_name, recommend_type)
        $redisearch.expire(key_name, 3600)
      else
        recommend_type = value.to_i
      end

      5.times do |i|
        offset = i * 20
        4.times do |j|
          recommend = fetch_gorse(recommend_type + j, recommend, user_id, type, offset, used, key)
          next unless recommend.size >= 20
          $redisearch.set("#{user_id}_gorse_#{key}", (recommend_type + 1) % 3, keepttl: true)
          break
        end
        break if recommend.size >= 20
      end
      puts recommend.inspect

      if recommend.present?
        recommend.each do |item|
          UserRedisSearch.insert_item(category, user_id, item[:status_id], item[:status_id], 0, item[:owner_id], nil, 'gorse')
        end
      end
    end

    def fetch_gorse(recommend_type, recommend, user_id, type, offset, used, key)
      case recommend_type % 4
      when 0
        recommend += handle_data_popular(fetch_data("/api/latest/#{type}?n=20&offset=#{offset}"), used)
      when 1
        recommend += handle_data_popular(fetch_data("/api/popular/#{type}?n=20&offset=#{offset}"), used)
      when 2
        recommend += handle_data(fetch_data("/api/recommend/#{user_id}/#{type}?n=20&offset=#{offset}"), used)
      when 3
        key = "friend.#{user_id}.#{key}"
        RemoveCacheFeedWorker.perform_async('friend', user_id, key) unless $redisearch.exists?(key)
        friend_used = $redisearch.smembers(key).map(&:to_i) || []
        friends = Friendship.where(account_id: user_id).where.not(target_account_id: friend_used).select(:target_account_id).pluck(:target_account_id).sample(5)
        $redisearch.sadd?(key, friends) if friends.present?
        if friends.blank?
          neighbors = fetch_data("/api/user/#{user_id}/neighbors?n=5")
          friends = neighbors.map { |n| n['Id'] }
        end

        friends.each do |friend|
          recommend += handle_data(fetch_data("/api/recommend/#{friend}/#{type}?n=20"), used)
        end
        recommend.uniq! { |item| item[:status_id] }
      end
      recommend
    end

    def fetch_data(endpoint)
      response = HTTP.headers('X-API-Key' => ENV['GORSE_API_KEY']).get("#{ENV['GORSE_ENDPOINT']}#{endpoint}")
      response.status == 200 ? JSON.parse(response.body) || [] : []
    end

    def insert_items(data, type, user_id)
      data.each do |item|
        UserRedisSearch.insert_item(type, user_id, item['Id'].to_i, item['Score'].to_f, 0, item[:owner_id])
      end
    end

    def handle_data(recommend, used)
      response = []
      recommend.each do |item|
        item = item.split('_')
        next if item.count != 3
        status_id, owner, owner_id = item.map.with_index { |v, i| [0, 2].include?(i) ? v.to_i : v }
        next if owner_id == @user_id
        next if owner == 'user' && @block_user_id.include?(owner_id)
        next if owner == 'page' && @block_page_id.include?(owner_id)
        next if used.include?(status_id)
        response << { status_id: status_id, owner_id: owner_id }
      end
      response
    end

    def handle_data_popular(popular, used)
      response = []
      popular.each do |item|
        item = item['Id'].split('_')
        next if item.count != 3
        status_id, owner, owner_id = item.map.with_index { |v, i| [0, 2].include?(i) ? v.to_i : v }
        next if owner_id == @user_id
        next if owner == 'user' && @block_user_id.include?(owner_id)
        next if owner == 'page' && @block_page_id.include?(owner_id)
        next if used.include?(status_id)
        response << { status_id: status_id, owner_id: owner_id }
      end
      response
    end

    def recommend_once(user_id, limit, type = 'default')
      set_initial(user_id)
      api_endpoints = [
        "/api/recommend/#{user_id}/#{type}?n=20",
        "/api/popular/#{type}?n=20&user-id=#{user_id}",
        "/api/latest/#{type}?n=20&user-id=#{user_id}",
        "/api/popular/#{type}?n=20",
      ]
      recommend = []
      api_endpoints.each do |endpoint|
        handler = endpoint.include?('recommend') ? method(:handle_data) : method(:handle_data_popular)
        recommend = fetch_and_handle_data(endpoint, handler, recommend)
        break if recommend.size >= limit
      end
      recommend.sample(limit)
    end

    def fetch_and_handle_data(endpoint, handler, recommend)
      recommend += handler.call(fetch_data(endpoint), [])
      recommend
    end

    def set_initial(user_id)
      @user_id = user_id
      @account = Rails.cache.fetch("current_account-#{user_id}", expires_in: 1.day) { Account.find_by(id: user_id) }
      @block_user_id = @account&.excluded_from_timeline_account_ids || []
      @block_page_id = @account&.excluded_from_timeline_page_ids || []
    end

    def entity_recommend(account_id, type)
      recommend = fetch_entity("/api/recommend/#{account_id}/#{type}?n=20")
      recommend += fetch_entity("/api/popular/#{type}?n=20&user-id=#{account_id}").map { |item| item['Id'] } if recommend.size <= 50
      recommend = recommend.uniq.map { |item| [0, item] }.flatten
      $redis.zadd("#{account_id}:#{type}", recommend) if recommend.present?
    end

    def fetch_entity(endpoint)
      response = HTTP.headers('X-API-Key' => ENV['GORSE_ENTITY_API_KEY']).get("#{ENV['GORSE_ENTITY_ENDPOINT']}#{endpoint}")
      response.status == 200 ? JSON.parse(response.body) || [] : []
    end
  end
end
# if popular_data_filtered.present?
#   insert_items(popular_data_filtered, 'feed', user_id)
# else
#   latest_data = fetch_data("/api/items?n=300&offset=#{rand(1..700)}")
#   latest_data_filtered = latest_data['Items'].reject { |item| !item['Categories'].include?('post') || used.include?(item['ItemId'].to_i) }.sample(20)
#   abort latest_data_filtered.inspect
#   latest_data_filtered.each do |item|
#     UserRedisSearch.insert_item('feed', user_id, item['ItemId'].to_i, item['ItemId'].to_i)
#   end
# end
