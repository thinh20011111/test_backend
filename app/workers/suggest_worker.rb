# frozen_string_literal: true

class SuggestWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(entity_id, id, type, skip_filter = false, created_at = nil)
    @type = type
    @skip_filter = skip_filter
    @created_at = created_at
    case @type
    when 'group'
      klass = Group
    when 'page'
      klass = Page
    when 'event'
      klass = Event
    when 'friendship', 'account_moment'
      klass = Account
    when 'moment', 'watch', 'livestream', 'livestream_game', 'livestream_marketplace', 'home', 'home_page', 'home_group'
      klass = Status
    end
    unless klass.nil?
      @entity = klass.find(entity_id)
      @follower = Account.find(id)
      check_and_insert
    end
  rescue ActiveRecord::RecordNotFound
    true
  end

  private

  def check_and_insert
    return if suggestion_filtered?
    perform_push
    # perform_notify if notify?
  end

  def suggestion_filtered?
    SuggestionManager.instance.filter?(@type, @entity, @follower) && !@skip_filter
  end

  # def notify?
  #   return false if @status.reblog? || (@status.reply? && @status.in_reply_to_account_id != @status.account_id)

  #   Follow.find_by(account: @follower, target_account: @status.account)&.notify?
  # end

  def perform_push
    score = calculate_score_entity
    SuggestionManager.instance.push_to_suggestion(@follower, @entity, @type, score)
  end

  # def perform_notify
  #   NotifyService.new.call(@follower, :status, @status)
  # end

  def calculate_score_entity
    score = 0
    case @type
    when 'home', 'home_group', 'home_page'
      score = score_feed_status
    when 'group'
      score = score_group
    when 'page'
      score = score_page
    when 'moment'
      score = score_moment
    when 'watch'
      score = score_watch
    when 'livestream', 'livestream_game', 'livestream_marketplace'
      score = score_livestream
    when 'event'
      score = score_event
    when 'friendship'
      score = score_account
    when 'account_moment'
      score = score_account_moment
    end
    Mastodon::Snowflake.id_at(score)
  end

  def score_group
    last_status_at = date_score(@entity.last_status_at.to_i)
    member_count = @entity.group_accounts.where(created_at: 7.days.ago..Time.now.utc).count
    status_count = @entity.statuses.where(created_at: 7.days.ago..Time.now.utc).count
    favourite_count = @entity.favourites.where(created_at: 7.days.ago..Time.now.utc).count
    friend_member = @entity.accounts.where(id: @follower.friendships.pluck(:target_account_id)).count
    group_same_category = @follower.groups.where(category_id: @entity.category_id).count
    # reputation_member = reputation_score(Group.maximum(:member_count) / 3)
    last_status_at * 50 + [60 * (group_same_category * 12 + member_count * 10 + friend_member * 8 + favourite_count * 5 + status_count * 3), 30_240_000].max
  end

  def score_page
    last_status_at = date_score(@entity.last_status_at.to_i)
    like_count = @entity.page_likes.where(created_at: 7.days.ago..Time.now.utc).count
    status_count = @entity.statuses.where(created_at: 7.days.ago..Time.now.utc).count
    favourite_count = @entity.favourites.where(created_at: 7.days.ago..Time.now.utc).count
    friend_like = @entity.accounts.where(id: @follower.friendships.pluck(:target_account_id)).count
    page_same_category = @follower.pages.includes(:page_categories).where(page_categories: { id: @entity.page_categories.pluck(:id) }).count
    # reputation_member = reputation_score(Page.maximum(:like_count) / 3)
    last_status_at * 50 + [60 * (page_same_category * 12 + like_count * 10 + friend_like * 8 + favourite_count * 5 + status_count * 3), 30_240_000].max
  end

  def score_moment
    updated_at = date_score(@entity.updated_at.to_i)
    favourite_count = @entity.favourites.where(created_at: 7.days.ago..Time.now.utc).count
    comment_count = @entity.replies.where(created_at: 7.days.ago..Time.now.utc).count
    share_count = @entity.reblogs.where(created_at: 7.days.ago..Time.now.utc).count
    friend_like = @entity.favourites.where(id: @follower.friendships.pluck(:target_account_id)).count
    # reputation_favourite = reputation_score(StatusStat.maximum(:favourites_count) / 3)
    updated_at * 50 + [60 * (share_count * 7 + friend_like * 7 + comment_count * 5 + favourite_count * 5), 30_240_000].max
  end

  def score_feed_status
    updated_at = date_score(@created_at || @entity.updated_at.to_i)
    favourite_count = @entity.favourites.where(created_at: 2.days.ago..Time.now.utc).count
    comment_count = @entity.replies.where(created_at: 2.days.ago..Time.now.utc).count
    share_count = @entity.reblogs.where(created_at: 2.days.ago..Time.now.utc).count
    # reputation_favourite = reputation_score(StatusStat.maximum(:favourites_count) / 3)
    updated_at * 50 + [60 * (share_count * 4 + comment_count * 3 + favourite_count * 3), 30_240_000].max
  end

  def score_watch
    updated_at = date_score(@entity.updated_at.to_i)
    favourite_count = @entity.favourites.where(created_at: 7.days.ago..Time.now.utc).count
    comment_count = @entity.replies.where(created_at: 7.days.ago..Time.now.utc).count
    share_count = @entity.reblogs.where(created_at: 7.days.ago..Time.now.utc).count
    friend_like = @entity.favourites.where(id: @follower.friendships.pluck(:target_account_id)).count
    # reputation_favourite = reputation_score(StatusStat.maximum(:favourites_count) / 3)
    updated_at * 50 + [60 * (share_count * 7 + friend_like * 7 + comment_count * 5 + favourite_count * 5), 30_240_000].max
  end

  def score_livestream
    updated_at = date_score(@entity.updated_at.to_i)
    favourite_count = @entity.favourites.where(created_at: 1.day.ago..Time.now.utc).count
    comment_count = @entity.replies.where(created_at: 1.day.ago..Time.now.utc).count
    share_count = @entity.reblogs.where(created_at: 1.day.ago..Time.now.utc).count
    friend_like = @entity.favourites.where(id: @follower.friendships.pluck(:target_account_id)).count
    # reputation_favourite = reputation_score(StatusStat.maximum(:favourites_count) / 3)
    updated_at * 50 + [60 * (share_count * 7 + friend_like * 7 + comment_count * 5 + favourite_count * 5), 30_240_000].max
  end

  def score_event
    start_time = if @entity.status != 'suggestion'
                   date_score(@entity.start_time.to_i)
                 else
                   date_score(Time.now.utc.to_i)
                 end

    follower_count = @entity.event_accounts.where(created_at: 7.days.ago..Time.now.utc).count
    status_count = @entity.statuses_count
    friend_member = @entity.accounts.where(id: @follower.friendships.pluck(:target_account_id)).count
    event_same_category = @follower.events.where(category_id: @entity.category_id).count
    if @entity.location.blank? || @follower.location.blank?
      distance = 0
    else
      factory = RGeo::Geographic.spherical_factory(srid: 4326)
      entity_location = if @entity.location.present?
                          factory.point(@entity.location['lng'], @entity.location['lat'])
                        else
                          nil
                        end
      follower_location = if @follower.location.present?
                            factory.point(@follower.location['lng'], @follower.location['lat'])
                          else
                            nil
                          end
      distance = Geocoder::Calculations.distance_between([entity_location.latitude, entity_location.longitude], [follower_location.latitude, follower_location.longitude])
      distance = gausses_score(distance * 1.609344, 300, 0, 0)
    end
    start_time * 50 + [60 * (status_count * 5 + follower_count * 10 + event_same_category * 12 + friend_member * 8 + distance * 50), 30_240_000].max
  end

  def score_account
    mutual_friend_count = Friendship.where(target_account_id: @follower.id)
                                    .where(account_id: Friendship.where(account_id: @entity.id).select(:target_account_id))
                                    .count
    mutual_friend_count
  end

  def score_account_moment
    certified = @entity.certified ? 50 : 0
    # Truy vấn số lượng favorites của account_id đối với các status có post_type = moment trong 30 ngày gần nhất
    favourite_count = Favourite.joins(:status)
                               .where(account_id: @entity.id)
                               .where(statuses: { post_type: 'moment' })
                               .where('favourites.created_at >= ?', 30.days.ago)
                               .count
    comments_count = Status.where(in_reply_to_id: Status.where(account_id: @entity.id, post_type: 'moment').where('created_at >= ?', 30.days.ago).select(:id))
                           .where('created_at >= ?', 30.days.ago)
                           .count
    certified + favourite_count + comments_count
  end

  def gausses_score(value, scale, offset, origin = 0, decay = 0.5)
    sigma = -scale**2 / (2 * Math.log(decay))
    Math.exp(-0.5 * [(value - origin).abs - offset, 0].max**2 / sigma)
  end

  def date_score(value)
    value - 1_640_995_200
  end

  def reputation_score(value, pivot = 1)
    value / (value + pivot)
  end
end
