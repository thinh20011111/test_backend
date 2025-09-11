# frozen_string_literal: true
# == Schema Information
#
# Table name: favourites
#
#  id               :bigint(8)        not null, primary key
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :bigint(8)        not null
#  status_id        :bigint(8)        not null
#  custom_vote_type :string
#  page_id          :bigint(8)
#

class Favourite < ApplicationRecord
  include Paginable
  include Cacheable

  update_index('statuses', :status)
  attr_accessor :suggested_by

  scope :limited_favourites, lambda { limit(3) }

  belongs_to :account, inverse_of: :favourites
  belongs_to :status,  inverse_of: :favourites
  belongs_to :page, inverse_of: :favourites, optional: true

  has_many :notifications, as: :activity, dependent: :destroy

  validates :status_id, uniqueness: { scope: [:account_id, :page_id] }

  # before_validation do
  #   self.status = status.reblog if status&.reblog?
  # end

  after_create :increment_cache_counters
  after_update :update_cache_counters
  after_destroy :decrement_cache_counters
  after_destroy :invalidate_cleanup_info
  after_commit :push_recommendation

  def destroy_callback
    decrement_cache_counters
    invalidate_cleanup_info
    push_delete_recommendation
  end

  private

  def increment_cache_counters
    field = "custom_#{custom_vote_type}s_count"
    status_stat = StatusStat.where(status_id: status&.id).first_or_initialize
    status_stat.save unless status_stat.persisted?
    StatusStat.where(status_id: status&.id).update_all("#{field} = COALESCE(#{field}, 0) + 1, favourites_count = COALESCE(favourites_count, 0) + 1, engagement = COALESCE(engagement, 0) + 1, updated_at = CURRENT_TIMESTAMP")
    update_status_cache
    if status.page_id.present?
      status.page&.increment!('like_count')
    end
  end

  def update_cache_counters
    old_field = "custom_#{custom_vote_type_before_last_save}s_count"
    field = "custom_#{custom_vote_type}s_count"
    if old_field != field
      StatusStat.where(status_id: status&.id).update_all("#{old_field} = GREATEST(COALESCE(#{old_field}, 0) - 1, 0), #{field} = COALESCE(#{field}, 0) + 1, updated_at = CURRENT_TIMESTAMP")
      update_status_cache
    end
  end

  def decrement_cache_counters
    return if association(:status).loaded? && status.marked_for_destruction?
    field = "custom_#{custom_vote_type}s_count"
    StatusStat.where(status_id: status&.id).update_all("#{field} = GREATEST(COALESCE(#{field}, 0) - 1, 0), favourites_count = GREATEST(COALESCE(favourites_count, 0) - 1, 0), engagement = GREATEST(COALESCE(engagement, 0) - 1, 0), updated_at = CURRENT_TIMESTAMP")
    update_status_cache
    if status.page_id.present?
      status.page&.decrement!('like_count')
    end
  end

  def invalidate_cleanup_info
    return unless status&.account_id == account_id && account.local?

    account.statuses_cleanup_policy&.invalidate_last_inspected(status, :unfav)
  end

  def push_recommendation
    UpdateAccountProducer.call({ account_id: account_id.to_s, categories: status.post_category_id == Status::CATEGORY_UNKNOW ? [] : [status.post_category.name], labels: status.related_category })
    if status.created_at > 5.days.ago && status.in_reply_to_id.nil? && status&.visibility == 'public' && status.distribution_status? && status.push_gorse? && status.creator_identity_verified?
      owner = 'user'
      owner_id = status&.account_id
      if status&.page_id.present?
        owner = 'page'
        owner_id = status&.page_id
      end
      # category = if status&.group_id.present?
      #              'group_post'
      #            elsif status&.page_id.present?
      #              owner = 'page'
      #              owner_id = status&.page_id
      #              'page_post'
      #            else
      #              'post'
      #            end
      # FriendSuggestProducer.call(account_id, status_id, status.post_type, status.page_owner_id || status.account_id) if status.group_id.nil? && status&.visibility == 'public'
      ArticleProducer.call({
                             command: 'react',
                            department: 'user_react',
                            data: [{ 'account_id' => account_id, 'status_id' => status_id, 'custom_vote_type' => custom_vote_type, 'post_type' => status&.post_type, 'visibility' => status&.visibility, 'owner' => owner, 'owner_id' => owner_id, 'created_at' => created_at }],
                            sender: account_id,
                             # category: category,
                           })
    end
  end

  def push_delete_recommendation
    ArticleProducer.call({
                           command: 'delete_react',
                           department: 'user_react',
                           data: [self],
                           sender: account_id,
                         })
  end

  def update_status_cache
    status = Rails.cache.read("statuses/#{status_id}")
    if status.nil?
      Rails.cache.write("statuses/#{status_id}", Status.with_includes.find_by(id: status_id), expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
    else
      status.status_stat = StatusStat.find_by(status_id: status_id)
      Rails.cache.write("statuses/#{status_id}", status, expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
    end
  end
end
