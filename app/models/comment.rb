# == Schema Information
#
# Table name: comments
#
#  id               :bigint(8)        not null, primary key
#  account_id       :bigint(8)        not null
#  status_id        :bigint(8)        not null
#  page_owner_id    :bigint(8)
#  comment_id       :bigint(8)
#  text             :text
#  sensitive        :boolean          default(FALSE)
#  rate_limit       :boolean          default(FALSE)
#  in_reply_to_id   :bigint(8)
#  extra_body       :jsonb
#  revised_at       :datetime
#  deleted_at       :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  processing       :integer          default("done")
#  post_category_id :bigint(8)
#
class Comment < ApplicationRecord
  include RateLimitable
  include Discard::Model
  self.discard_column = :deleted_at
  rate_limit by: :account
  enum processing: [:done, :pending, :ended_live]
  validates :text, presence: true, unless: -> { with_extra_body? || with_post_type_media? }
  validates :text, length: { maximum: 8000 }

  def with_extra_body?
    if extra_body.instance_of?(String)
      !JSON.parse(extra_body).presence.nil?
    else
      !extra_body.presence.nil?
    end
  end

  def with_post_type_media?
    comment_attachments.any?
  end

  belongs_to :thread, foreign_key: 'in_reply_to_id', class_name: 'Comment', inverse_of: :replies, optional: true
  has_many :replies, foreign_key: 'in_reply_to_id', class_name: 'Comment', inverse_of: :thread

  belongs_to :account
  belongs_to :status
  belongs_to :page_owner, class_name: 'Page', foreign_key: :page_owner_id, optional: true
  has_one :comment_stat
  has_many :comment_attachments
  has_many :comment_favourites
  has_many :comment_tags

  scope :highly_rated, -> {
    includes(:comment_stat)
      .where(comment_stat: { replies_count: 5..Float::INFINITY }, in_reply_to_id: nil)
      .or(where(comment_stat: { favourites_count: 5..Float::INFINITY }))
      .reorder(id: :desc)
      .limited_comments
  }
  scope :limited_comments, lambda { limit(1) }
  scope :oldest, -> { reorder(id: :asc) }
  scope :top, -> {
    select('comments.*, COALESCE(comment_stats.favourites_count, 0) AS favcount')
      .left_outer_joins(:comment_stat)
      .reorder(Arel.sql('COALESCE(comment_stats.favourites_count, 0) DESC, comments.id ASC'))
  }
  def replies_count
    comment_stat&.replies_count || 0
  end

  def commenters_count
    comment_stat&.commenters_count || 0
  end

  def reactions
    [
      {
        "type": 'like',
        "likes_count": custom_likes_count,
      },
      {
        "type": 'haha',
        "hahas_count": custom_hahas_count,
      },
      {
        "type": 'angry',
        "angrys_count": custom_angrys_count,
      },
      {
        "type": 'love',
        "loves_count": custom_loves_count,
      },
      {
        "type": 'sad',
        "sads_count": custom_sads_count,
      },
      {
        "type": 'wow',
        "wows_count": custom_wows_count,
      },
      {
        "type": 'yay',
        "yays_count": custom_yays_count,
      },
      # {
      #   "type": 'comment',
      #   "comment_count": custom_comment_count,
      # },
    ]
  end

  def favourites_count
    comment_stat&.favourites_count || 0
  end

  def custom_likes_count
    comment_stat&.custom_likes_count || 0
  end

  def custom_hahas_count
    comment_stat&.custom_hahas_count || 0
  end

  def custom_angrys_count
    comment_stat&.custom_angrys_count || 0
  end

  def custom_loves_count
    comment_stat&.custom_loves_count || 0
  end

  def custom_sads_count
    comment_stat&.custom_sads_count || 0
  end

  def custom_wows_count
    comment_stat&.custom_wows_count || 0
  end

  def custom_yays_count
    comment_stat&.custom_yays_count || 0
  end

  def update_comment_stat!(attrs)
    return if marked_for_destruction? || destroyed?

    comment_stat.update(attrs)
  end

  def increment_count!(key)
    update_comment_stat!(key => public_send(key) + 1)
  end

  def decrement_count!(key, value = 1)
    update_comment_stat!(key => [public_send(key) - value, 0].max)
  end

  def content
    text
  end

  scope :recent, -> { reorder(id: :desc) }

  after_create_commit  :increment_counter_caches
  after_destroy_commit :decrement_counter_caches

  def increment_counter_caches
    status&.increment_count!(:replies_total)
    status&.increment_count!(:replies_count) if in_reply_to_id.nil?
    thread&.increment_count!(:replies_count) if in_reply_to_id

    thread&.increment_count!(:commenters_count) unless Comment.where(in_reply_to_id: in_reply_to_id, account_id: account_id).where.not(id: id).exists?
    status&.increment_count!(:commenters_count) unless Comment.where(status_id: status.id, account_id: account_id).where.not(id: id).exists?
  end

  def decrement_counter_caches
    status&.decrement_count!(:replies_total)
    status&.decrement_count!(:replies_count) if in_reply_to_id.nil?
    thread&.decrement_count!(:replies_count) if in_reply_to_id

    thread&.decrement_count!(:commenters_count) unless Comment.where(in_reply_to_id: in_reply_to_id, account_id: account_id).where.not(id: id).exists?
    status&.decrement_count!(:commenters_count) unless Comment.where(status_id: status.id, account_id: account_id).where.not(id: id).exists?
  end

  def comment_stat
    super || build_comment_stat
  end

  def push_recommendation
    UpdateAccountProducer.call({ account_id: account_id.to_s, categories: status.post_category_id == Status::CATEGORY_UNKNOW ? [] : [status.post_category.name], labels: status.related_category })
    if status.created_at > 5.days.ago && in_reply_to_id.nil? && status.distribution_status? && status.push_gorse? && status.creator_identity_verified?
      command = 'comment'

      if status&.page_id.present?
        owner = 'page'
        owner_id = status&.page_id
      else
        owner = 'user'
        owner_id = status&.account_id
      end
      data = {
        'account_id' => account_id,
        'in_reply_to_id' => status_id,
        'thread_owner' => owner,
        'thread_owner_id' => owner_id,
        'thread_post_type' => status&.post_type,
        'created_at' => created_at,
        'thread_visibility' => status&.visibility,
      }
      # FriendSuggestProducer.call(account_id, status_id, status.post_type, status.page_owner_id || status.account_id) if status.group_id.nil? && status&.visibility == 'public' && status.created_at > 5.hours.ago

      ArticleProducer.call({
                             command: command,
        department: 'user_post_status',
        data: [data],
        sender: account_id,
        group_private: status.group&.is_private ? true : false,
                           })
    end
  end

  class << self
    def reactions_map(comment_ids, account_id)
      CommentFavourite.select('comment_id', 'custom_vote_type').where(comment_id: comment_ids).where(account_id: account_id, page_id: nil).each_with_object({}) { |f, h| h[f.comment_id] = f.custom_vote_type }
    end
  end
end
