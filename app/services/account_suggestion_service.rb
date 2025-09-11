# frozen_string_literal: true

class AccountSuggestionService < BaseService
  attr_reader :query, :limit, :offset, :options, :account

  include CacheConcern
  include Redisable

  def call(query, account = nil, options = {})
    @acct_hint = query&.start_with?('@')
    @query     = query&.strip&.gsub(/\A@/, '')
    @limit     = options[:limit].to_i

    @offset    = options[:offset].to_i
    @options   = options
    @account   = account

    search_service_results.compact.uniq
  end

  private

  def search_service_results
    return [] if limit < 1

    search_results
  end

  def search_results
    return [] if limit_for_non_exact_results.zero?

    @search_results ||= begin
      results = from_elasticsearch if Chewy.enabled?
      results
    end
  end

  def from_elasticsearch
    must_clauses = if query
                     [{ multi_match: { query: terms_for_query, fields: likely_acct? ? %w(acct.edge_ngram acct) : %w(acct.edge_ngram acct display_name.edge_ngram display_name), type: 'most_fields', operator: 'and' } }]
                   else
                     []
                   end
    should_clauses = []
    must_not_clauses = [{ terms: { id: block_ids + friend_ids + exclude_user_ids + exclude_friendship_request_ids + un_friend_suggestions_ids + suspended_ids } },
                        { term: { display_name: '' } },
                        { term: { locked: true } }]

    if account
      interaction_ids = redis.zrevrange("interactions:#{account.id}", 0, 90).map(&:to_i)
      should_clauses << { terms: { id: interaction_ids, boost: 100 } } if interaction_ids.present?
      should_clauses << { terms: { id: mutual_friend_ids, boost: 100 } } if mutual_friend_ids.present?
      should_clauses << { match_all: {} }
    end

    query     = { bool: { must: must_clauses, must_not: must_not_clauses, should: should_clauses } }
    functions = [reputation_score_function, followers_score_function, time_distance_function]
    functions << location_distance_function if account[:location]

    AccountsIndex.query(function_score: { query: query, functions: functions, boost_mode: 'sum', score_mode: 'avg' })
                 .limit(limit_for_non_exact_results)
                 .offset(offset)
                 .pluck(:id)
  rescue Faraday::ConnectionFailed, Parslet::ParseFailed
    nil
  end

  def reputation_score_function
    {
      script_score: {
        script: {
          source: "(doc['followers_count'].value + 0.0) / (doc['followers_count'].value + doc['following_count'].value + 1)",
        },
      },
    }
  end

  def followers_score_function
    {
      field_value_factor: {
        field: 'followers_count',
        modifier: 'log2p',
        missing: 0,
      },
    }
  end

  def time_distance_function
    {
      gauss: {
        last_status_at: {
          scale: '30d',
          offset: '30d',
          decay: 0.3,
        },
      },
    }
  end

  def location_distance_function
    {
      gauss: {
        location: {
          origin: account[:location],
          scale: '120km',
        },
      },
    }
  end

  # def parse_wkt(location)
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lon': point.longitude,
  #   }
  # end

  def friend_ids
    @friend_ids ||= account.friendships.pluck(:account_id) + [account.id]
  end

  def block_ids
    @block_ids ||= account.block_relationships.pluck(:target_account_id) + account.blocked_by_relationships.pluck(:account_id)
  end

  def exclude_user_ids
    Account.where(id: User.where(admin: true).or(User.where(moderator: true)).pluck(:account_id)).or(Account.where('id<0'))
           .or(Account.where(avatar_id: nil)).pluck(:id)
  end

  def exclude_friendship_request_ids
    FriendshipRequest.where(account_id: account.id, status: [:pending, :approved]).pluck(:target_account_id) + FriendshipRequest.where(target_account_id: account.id, status: [:pending, :approved]).pluck(:account_id)
  end

  def mutual_friend_ids
    Friendship.reorder(id: :desc).where(account_id: account.friendships.reorder(id: :desc).limit(3).pluck(:account_id)).limit(10).pluck(:target_account_id)
  end

  def un_friend_suggestions_ids
    UnFriendSuggestion.where(account_id: account.id).pluck(:target_account_id)
  end

  def suspended_ids
    Account.suspended.pluck(:id)
  end

  def limit_for_non_exact_results
    limit
  end

  def terms_for_query
    if domain_is_local?
      query_username
    else
      query
    end
  end

  def split_query_string
    @split_query_string ||= query.split('@')
  end

  def query_username
    @query_username ||= split_query_string.first || ''
  end

  def query_domain
    @query_domain ||= query_without_split? ? nil : split_query_string.last
  end

  def query_without_split?
    split_query_string.size == 1
  end

  def domain_is_local?
    @domain_is_local ||= TagManager.instance.local_domain?(query_domain)
  end

  def exact_match?
    exact_match.present?
  end

  def username_complete?
    query.include?('@') && "@#{query}".match?(/\A#{Account::MENTION_RE}\Z/)
  end

  def likely_acct?
    @acct_hint || username_complete?
  end
end
