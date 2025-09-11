# == Schema Information
#
# Table name: comment_favourites
#
#  id               :bigint(8)        not null, primary key
#  account_id       :bigint(8)        not null
#  favourite_id     :bigint(8)
#  comment_id       :bigint(8)
#  page_id          :bigint(8)
#  custom_vote_type :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class CommentFavourite < ApplicationRecord
  include Paginable
  attr_accessor :suggested_by

  belongs_to :account
  belongs_to :comment
  belongs_to :page, optional: true

  has_many :notifications, as: :activity, dependent: :destroy
  validates :comment_id, uniqueness: { scope: [:account_id, :page_id] }

  after_create :increment_cache_counters
  after_update :update_cache_counters
  after_destroy :decrement_cache_counters
  after_commit :remove_relationship_cache

  def remove_relationship_cache
    Rails.cache.delete_matched("comment_relationship:#{account_id}:#{comment_id}")
  end

  def destroy_callback
    decrement_cache_counters
  end

  private

  def increment_cache_counters
    field = "custom_#{custom_vote_type}s_count"
    comment_stat = CommentStat.where(comment_id: comment&.id).first_or_initialize
    comment_stat.save unless comment_stat.persisted?
    CommentStat.where(comment_id: comment&.id).update_all("#{field} = COALESCE(#{field}, 0) + 1, favourites_count = COALESCE(favourites_count, 0) + 1, updated_at = CURRENT_TIMESTAMP")
    update_comment_cache
  end

  def update_cache_counters
    old_field = "custom_#{custom_vote_type_before_last_save}s_count"
    field = "custom_#{custom_vote_type}s_count"
    if old_field != field
      CommentStat.where(comment_id: comment&.id).update_all("#{old_field} = GREATEST(COALESCE(#{old_field}, 0) - 1, 0), #{field} = COALESCE(#{field}, 0) + 1, updated_at = CURRENT_TIMESTAMP")
      update_comment_cache
    end
  end

  def decrement_cache_counters
    return if association(:comment).loaded? && comment.marked_for_destruction?
    field = "custom_#{custom_vote_type}s_count"
    CommentStat.where(comment_id: comment&.id).update_all("#{field} = GREATEST(COALESCE(#{field}, 0) - 1, 0), favourites_count = GREATEST(COALESCE(favourites_count, 0) - 1, 0), updated_at = CURRENT_TIMESTAMP")
    update_comment_cache
  end

  def update_comment_cache
    comment = Rails.cache.read("comment/#{comment_id}")
    if comment.nil?
      Rails.cache.write("comments/#{comment_id}", Comment.find_by(id: comment_id), expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
    else
      comment.comment_stat = CommentStat.find_by(comment_id: comment_id)
      Rails.cache.write("comments/#{comment_id}", comment, expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
    end
  end
end
