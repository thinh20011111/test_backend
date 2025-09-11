# frozen_string_literal: true

class SuggestionPostCategoryWorker
  include Sidekiq::Worker
  include Sidekiq::Status::Worker

  def perform(account_id, status_id, source_type)
    status = Status.where(id: status_id).first
    return if status.nil?
    return if status.page_id && (status.page.nil? || status.page.status != 'active' || status.page.statuses_count < 5)
    return if status.group_id && (status.group.nil? || !status.group.inactivate_reason.nil? || status.group.status != 'active')
    return if status.page_owner_id.nil? && (status.account.nil? || status.account.locked? || status.account.suspended?)
    # related_category_ids = PostCategory.where(name: status.related_category).pluck(:id)
    # Phân phối bài viết khác của account, page, group đấy
    scope = Status.where(page_id: status.page_id, group_id: status.group_id)
    if status.page_id.nil? && status.group_id.nil?
      scope = Status.where(account_id: status.account_id)
    end
    type = suggest_type(status)

    @suggestion_status = scope.without_replies.includes(:status_stat).where('statuses.created_at > ?', 5.days.ago).where(visibility: :public, post_type: status.post_type).where.not(id: status_id).reorder('status_stats.replies_count desc').first
    Rails.logger.info 'Distribution status' + @suggestion_status.inspect
    if @suggestion_status && @suggestion_status.distribution_status? && @suggestion_status.creator_identity_verified?
      # SuggestWorker.new.perform(@suggestion_status.id, account_id, type, true, Time.now.utc.to_i)

      # SuggestionProducer.call({ entity_id: @suggestion_status.id, follower_id: account_id, type: type, score: Time.now.utc.to_i, skip_filter: true })

    end
    # Phân phối bài viết tương tự
    [status.post_category_id].each do |post_category_id|
      return if post_category_id.nil?
      post_category = PostCategory.find(post_category_id)
      next unless post_category && post_category.id != 288
      query = Status.without_replies.includes(:status_stat).where('statuses.created_at > ?', 5.days.ago).where(visibility: :public, post_type: [:default, :watch, :moment])
                    .where(post_category_id: post_category.id)
                    .where.not(id: WatchHistory.where(account_id: account_id).select(:status_id))
                    .where.not(id: account_id)
                    .where(page_id: [nil, Distribution.where(account_id: account_id, entity_type: 'Page').select(:entity_id)], group_id: [nil, Distribution.where(account_id: account_id, entity_type: 'Group').select(:entity_id)])
                    .reorder('status_stats.replies_count desc')
      query = query.where.not(id: @suggestion_status.id) if @suggestion_status
      @entity = query.first
      return if @entity.nil?
      type = suggest_type(@entity)
      if @entity.distribution_status?
        Rails.logger.info 'Distribution status' + @entity.inspect

        SuggestWorker.new.perform(@entity.id, account_id, type, true, Time.now.utc.to_i)
        SuggestionProducer.call({ entity_id: @entity.id, follower_id: account_id, type: type, skip_filter: true, score: Time.now.utc.to_i })
      end

      @suggestion = SuggestionPostCategory.where(account_id: account_id, post_category_id: post_category_id).first_or_initialize
      if @suggestion.persisted?
        @suggestion.increment!(:views_count)
      else
        source_type = 'suggest'
        if !status.page_id.nil?
          if PageLike.where(account_id: account_id, page_id: status.page_id).exists?
            source_type = 'page_like'
          end
        elsif !status.group_id.nil?
          if GroupAccount.where(account_id: account_id, group_id: status.group_id).exists?
            source_type = 'group_account'
          end
        elsif Follow.where(account_id: account_id, target_account_id: status.account_id).exists?
          source_type = 'follow'
        end
        @suggestion.source_type = source_type
        @suggestion.save
      end
    end
  end

  private

  def suggest_type(status)
    type = status.post_type
    if type == 'default'
      type = if status.page_id
               'home_page'
             elsif status.group_id
               'home_group'
             else
               'home_account'
             end
    end
    type
  end
end
