# frozen_string_literal: true
class UserRedisSearch
  class << self
    def redisearch
      $redisearch
    end

    def check_redis
      redisearch.ping
      true
    rescue StandardError
      false
    end

    def create_index(type, user_id)
      index_name = "#{type}-#{user_id}"

      redisearch.call('FT.CREATE', index_name, 'ON', 'HASH', 'PREFIX', '1', "#{index_name}:",
                      'SCHEMA',
                      'id', 'NUMERIC',
                      's', 'NUMERIC',            # score
                      'a', 'NUMERIC',            # adult
                      'g', 'TEXT',               # genre
                      'k', 'TEXT',               # keyword
                      'l', 'TEXT',               # original language
                      'r', 'NUMERIC')            # read time
    rescue StandardError
      true
    end

    def index_document(type, user_id, status_id, score, r = 0, a = 0, g = '', k = '', l = '')
      create_index(type, user_id)
      insert_item(type, user_id, status_id, score, r, a, g, k, l)
    end

    def insert_item(type, user_id, status_id, score, r = 0, a = 0, g = '', k = '', l = '')
      doc_id = "#{type}-#{user_id}:#{status_id}" # Tạo ID duy nhất cho document

      begin
        # Kiểm tra xem document có tồn tại không
        existing_record = redisearch.call('HGETALL', doc_id)
        existing_data = Hash[*existing_record] unless existing_record.empty?

        # Nếu bản ghi đã tồn tại và r == 1, không cập nhật
        r = existing_data['r'].to_i if r&.zero? && existing_data && existing_data['r'].to_i.positive?

        # Cập nhật giá trị `k`
        # if k.present? && existing_data
        #   existing_k = existing_data['k'].to_s
        #   k = existing_k.split(', ').include?(k) ? existing_k : "#{existing_k}, #{k}"
        # end

        query = "@a:[#{a} #{a}]"
        search_result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", query, 'SORTBY', 'id', 'ASC', 'LIMIT', 0, 3)
        existing_count = search_result[0]  # First element is count

        if existing_count.to_i >= 3
          oldest_doc_id = search_result[1] # First document's ID
          redisearch.call('DEL', oldest_doc_id)
        else
          query = '*'
          search_result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", query, 'SORTBY', 'id', 'ASC')
          existing_count = search_result[0]
          if existing_count.to_i >= 10
            oldest_doc_id = search_result[1]
            redisearch.call('DEL', oldest_doc_id)
          end
        end

        # Tiến hành cập nhật dữ liệu
        redisearch.call('HSET', doc_id,
                        'id', status_id,
                        's', score,
                        'a', a,
                        'g', g,
                        'k', k,
                        'l', l,
                        'r', r)
        ttl = redisearch.call('TTL', doc_id)
        redisearch.call('EXPIRE', doc_id, 21_600) if ttl == -1
      rescue StandardError => e
        raise e
      end
    end

    # def search_by_timestamp(type, user_id, timestamp)
    #   result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", "@t:[#{timestamp[0]} #{timestamp[1]}]")
    #   format_result(result)
    # rescue Redis::CommandError
    #   true
    # end

    def get_by_limit(type, user_id, limit = 10, offset = 0)
      result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", '@r:[0 0]', 'SORTBY', 's', 'DESC', 'LIMIT', offset, limit)
      format_result(result)
    rescue StandardError
      []
    end

    def get_by_limit_include_read(type, user_id, limit = 10, offset = 0)
      result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", '*', 'SORTBY', 's', 'DESC', 'LIMIT', offset, limit)
      format_result(result)
    rescue StandardError
      []
    end

    def get_all(type, user_id)
      result = redisearch.call('FT.SEARCH', "#{type}-#{user_id}", '*', 'LIMIT', 0, 100)
      format_result(result)
    end

    def remove(type, user_id, status_ids)
      status_ids.each do |id|
        remove_item(type, user_id, id)
      end
    end

    def remove_status_by_entity(entity)
      entity.statuses.where('created_at > ?', 5.hours.ago).select(:id).each do |status|
        pattern = "*#{status.id}"
        cursor = '0' # <- KHỞI TẠO ĐÚNG
        loop do
          cursor, keys = redisearch.scan(cursor, match: pattern, count: 10_000)
          unless keys.empty?
            redisearch.del(*keys)
            puts "Deleted keys: #{keys.join(', ')}"
          end
          break if cursor == '0'
        end
      end
    end

    def remove_item(type, user_id, id)
      redisearch.call('FT.DEL', "#{type}-#{user_id}", "#{type}-#{user_id}:#{id}")
    rescue StandardError
      true
    end

    def remove_all(status_id)
      lists = redisearch.call('FT._LIST')
      lists.each do |index|
        redisearch.call('FT.DEL', index, "#{index}:#{status_id}")
      end
    rescue StandardError
      true
    end

    def block_page(user_id, page_id)
      Status.where(page_id: page_id, post_type: [:default, :watch]).select(:id, :post_type).find_each do |status|
        type = status.post_type == 'watch' ? 'watch_feed' : 'feed'
        remove_item(type, user_id, status.id)
      end
    end

    def update_read_time(type, user_id, status_ids, read_time)
      status_ids.map!(&:to_i)
      status_ids.each do |status_id|
        item = format_result(redisearch.call('FT.SEARCH', "#{type}-#{user_id}", "@id:[#{status_id} #{status_id}]"))[0]
        insert_item(type, user_id, status_id, item['s'].to_f, read_time, item['a'].to_i, item['g'], item['k'], item['l'])
      end
    rescue StandardError
      true
    end

    def format_result(raw)
      if raw.present?
        raw.shift
        formatted_results = raw.each_slice(2).map do |_id, attributes|
          {
            **Hash[*attributes],
          }
        end
        return formatted_results
      end
      []
    end
  end
end
