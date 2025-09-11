# frozen_string_literal: true
# == Schema Information
#
# Table name: statuses
#
#  id                      :bigint(8)        not null, primary key
#  uri                     :string
#  text                    :text             default("")
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  in_reply_to_id          :bigint(8)
#  reblog_of_id            :bigint(8)
#  url                     :string
#  sensitive               :boolean          default(FALSE), not null
#  visibility              :integer          default("public"), not null
#  spoiler_text            :text             default(""), not null
#  reply                   :boolean          default(FALSE), not null
#  language                :string
#  conversation_id         :bigint(8)
#  local                   :boolean
#  account_id              :bigint(8)        not null
#  application_id          :bigint(8)
#  in_reply_to_account_id  :bigint(8)
#  poll_id                 :bigint(8)
#  deleted_at              :datetime
#  extra_body              :jsonb
#  status_background_id    :bigint(8)
#  status_activity_id      :bigint(8)
#  group_id                :bigint(8)
#  revised_at              :datetime
#  note                    :text
#  place_id                :bigint(8)
#  post_type               :string           default("default")
#  page_id                 :bigint(8)
#  tagable_page_id         :bigint(8)
#  album_id                :bigint(8)
#  event_id                :bigint(8)
#  status_question_id      :bigint(8)
#  page_owner_id           :bigint(8)
#  shared_page_id          :bigint(8)
#  shared_group_id         :bigint(8)
#  shared_event_id         :bigint(8)
#  off_comment             :boolean          default(FALSE)
#  target_account_id       :bigint(8)
#  comment_moderation      :string           default("public")
#  status_target_id        :bigint(8)
#  hidden                  :boolean          default(FALSE)
#  project_id              :bigint(8)
#  shared_project_id       :bigint(8)
#  shared_recruit_id       :bigint(8)
#  processing              :integer          default("done")
#  course_id               :bigint(8)
#  shared_course_id        :bigint(8)
#  post_id                 :string
#  product_id              :bigint(8)
#  shared_product_id       :bigint(8)
#  post_category_id        :bigint(8)
#  related_category        :string           default([]), is an Array
#  livestream_type         :string
#  shared_music_id         :bigint(8)
#  source_deleted          :boolean          default(FALSE)
#  share_product_or_course :jsonb
#  count_report            :integer          default(0)
#  backdated_timestamp     :bigint(8)
#  backdated_time          :datetime
#  share_status_account_id :bigint(8)
#  share_status_page_id    :bigint(8)
#

class Status < ApplicationRecord
  CATEGORY_DOC_HAI = 1
  CATEGORY_UNDISTRIBUTED = 2
  CATEGORY_UNKNOW = 288
  attr_readonly :group_id, :page_id, :account_id, :event_id, :page_owner_id, :post_id

  before_destroy :unlink_from_conversations

  before_create :set_backdated_time_value

  include Discard::Model
  include Paginable
  include PgSearch::Model
  include Cacheable
  include StatusThreadingConcern
  include RateLimitable
  include AttachmentLinkedConcern

  rate_limit by: :account, family: :statuses

  self.discard_column = :deleted_at

  # If `override_timestamps` is set at creation time, Snowflake ID creation
  # will be based on current time instead of `created_at`
  attr_accessor :override_timestamps, :score, :suggested_by

  update_index('statuses', :proper)

  enum visibility: [:public, :friend, :private, :direct, :limited, :private_group, :pending, :rejected, :scheduled, :draft], _suffix: :visibility
  enum processing: [:done, :pending, :ended_live]
  enum post_type:  {
    default: 'default',
    media: 'media',
    group_banner: 'group_banner',
    account_avatar: 'account_avatar',
    account_banner: 'account_banner',
    page_avatar: 'page_avatar',
    page_banner: 'page_banner',
    question: 'question',
    moment: 'moment',
    event_banner: 'event_banner',
    recruit_shared: 'recruit_shared',
    project_banner: 'project_banner',
    project_shared: 'project_shared',
    event_shared: 'event_shared',
    event_created: 'event_created',
    watch: 'watch',
    target: 'target',
    livestream: 'livestream',
    rating: 'rating',
  }

  enum comment_moderation:  {
    public: 'public',
    friend: 'friend',
    tag: 'tag',
    follow: 'follow',
  }, _suffix: :comment_moderation

  enum livestream_type:  {
    game: 'game',
    marketplace: 'marketplace',
  }, _suffix: :livestream

  belongs_to :application, class_name: 'Doorkeeper::Application', optional: true

  belongs_to :account, inverse_of: :statuses
  belongs_to :target_account, class_name: 'Account', foreign_key: 'target_account_id', optional: true

  belongs_to :in_reply_to_account, foreign_key: 'in_reply_to_account_id', class_name: 'Account', optional: true
  belongs_to :conversation, optional: true
  belongs_to :preloadable_poll, class_name: 'Poll', foreign_key: 'poll_id', optional: true

  belongs_to :thread, foreign_key: 'in_reply_to_id', class_name: 'Status', inverse_of: :replies, optional: true
  belongs_to :reblog, foreign_key: 'reblog_of_id', class_name: 'Status', inverse_of: :reblogs, optional: true
  belongs_to :group, optional: true
  belongs_to :post_category, optional: true

  belongs_to :status_background, inverse_of: :statuses, optional: true
  belongs_to :status_activity, inverse_of: :statuses, optional: true
  belongs_to :tagable_page, class_name: 'Page', optional: true
  belongs_to :place, inverse_of: :statuses, foreign_key: 'place_id', class_name: 'Page', optional: true
  belongs_to :page, foreign_key: 'page_id', class_name: 'Page', optional: true
  belongs_to :page_owner, class_name: 'Page', optional: true
  belongs_to :album, optional: true
  belongs_to :event, optional: true
  belongs_to :project, optional: true
  belongs_to :course, optional: true
  belongs_to :shared_group, class_name: 'Group', optional: true
  belongs_to :shared_page, class_name: 'Page', optional: true
  belongs_to :shared_event, class_name: 'Event', optional: true
  belongs_to :shared_project, class_name: 'Project', optional: true
  belongs_to :shared_recruit, class_name: 'Recruit', optional: true
  belongs_to :shared_course, class_name: 'Course', optional: true
  belongs_to :shared_product, class_name: 'Product', optional: true
  belongs_to :shared_music, class_name: 'Music', optional: true

  has_many :likes, -> { where custom_vote_type: 'like' }, inverse_of: :status
  has_many :hahas, -> { where custom_vote_type: 'haha' }, inverse_of: :status
  has_many :angrys, -> { where custom_vote_type: 'angry' }, inverse_of: :status
  has_many :loves, -> { where custom_vote_type: 'love' }, inverse_of: :status
  has_many :sads, -> { where custom_vote_type: 'sad' }, inverse_of: :status
  has_many :wows, -> { where custom_vote_type: 'wow' }, inverse_of: :status
  has_many :yays, -> { where custom_vote_type: 'yay' }, inverse_of: :status
  has_many :favourites, inverse_of: :status, dependent: :destroy
  has_many :ordered_favourites, -> { order(updated_at: :desc).limited_favourites }, class_name: 'Favourite'
  has_many :account_favourites, through: :favourites, source: :account
  has_many :bookmarks, as: :entity, dependent: :destroy
  has_many :reblogs, foreign_key: 'reblog_of_id', class_name: 'Status', inverse_of: :reblog
  has_many :replies, -> { where in_reply_to_id: nil }, foreign_key: 'status_id', class_name: 'Comment', inverse_of: :thread

  has_many :highly_rated_replies, -> { highly_rated }, class_name: 'Comment', foreign_key: 'status_id'

  has_many :status_tags, dependent: :destroy, inverse_of: :status
  has_many :status_tag_with_includes, -> { includes(:entity) }, class_name: 'StatusTag'
  has_many :mentions, dependent: :destroy, inverse_of: :status
  has_many :active_mentions, -> { active }, class_name: 'Mention', inverse_of: :status
  has_many :ordered_mentions, -> { active.order(id: :asc).includes(:account) }, class_name: 'Mention'
  has_many :media_attachments, -> { order(position: :asc) }, dependent: :nullify
  has_one :status_media, foreign_key: 'status_media_id', class_name: 'MediaAttachment', dependent: :destroy
  has_many :status_media_array, foreign_key: 'status_media_id', class_name: 'MediaAttachment', dependent: :destroy

  has_many :watch_histories
  has_many :allow_notification_posts, inverse_of: :status

  has_one :banner, foreign_key: 'status_media_id', class_name: 'MediaAttachment', dependent: :destroy
  has_one :avatar_media, foreign_key: 'status_media_id', class_name: 'MediaAttachment', dependent: :destroy

  has_and_belongs_to_many :tags
  has_and_belongs_to_many :preview_cards

  has_one :notification, as: :activity, dependent: :destroy
  has_one :distribution, as: :entity, dependent: :destroy
  has_one :status_stat, inverse_of: :status
  has_one :poll, inverse_of: :status, dependent: :destroy
  has_one :status_question, dependent: :destroy
  has_one :status_target, dependent: :destroy
  has_one :life_event, inverse_of: :status, dependent: :destroy
  has_one :status_series, inverse_of: :status, dependent: :destroy
  has_one :series, through: :status_series
  has_one :status_pin

  validates :uri, uniqueness: true, presence: true, unless: :local?
  # validates :post_id, uniqueness: true, allow_blank: true
  validates :text, presence: true, length: { maximum: 60_000 }, unless: -> { with_extra_body? || reblog? || with_post_type_media? || share? || status_activity? || status_question? || place? || life_event? || source_deleted? || mentions? }
  validates :media_attachments, presence: true, unless: -> { !post_type_moment? }
  validates_with StatusLengthValidator
  validates_with DisallowedHashtagsValidator
  # validates :reblog, uniqueness: { scope: :account }, if: :reblog?
  validates :visibility, exclusion: { in: %w(direct limited) }, if: :reblog?
  validates :visibility, inclusion: { in: ['public'] }, if: :project?
  validates :visibility, inclusion: { in: ['public'] }, if: :course?

  accepts_nested_attributes_for :poll, :status_question, :life_event, :status_series, :status_target, :mentions, :allow_notification_posts

  # default_scope { recent.kept }

  scope :recent, -> { reorder(created_at: :desc) }
  scope :backdated, -> { reorder(backdated_timestamp: :desc) }
  scope :without_pending_process, -> { where.not(processing: :pending) }
  scope :without_bad_status, -> { where.not(post_category_id: [Status::CATEGORY_DOC_HAI]) }
  scope :without_distribute_status, -> { where.not(post_category_id: [Status::CATEGORY_DOC_HAI, Status::CATEGORY_UNDISTRIBUTED]) }
  scope :oldest, -> { reorder(id: :asc) }
  scope :top, -> { select('statuses.*, case when status_stats.favourites_count is null then 0 else status_stats.favourites_count end as favcount').left_outer_joins(:status_stat).reorder('favcount desc, statuses.id asc') }
  scope :remote, -> { where(local: false).where.not(uri: nil) }
  scope :local,  -> { where(local: true).or(where(uri: nil)) }
  scope :with_accounts, ->(ids) { where(id: ids).includes(:account) }
  # scope :without_replies, -> { where('statuses.reply = FALSE OR statuses.in_reply_to_account_id = statuses.account_id') }
  scope :without_replies, -> { where('statuses.reply = FALSE') }
  scope :with_replies, -> { where('statuses.reply = TRUE') }
  scope :no_post_type_media, -> { where(post_type: [:default, :account_avatar, :account_banner, :group_banner, :page_avatar, :page_banner, :event_banner, :project_banner, :moment, :watch, :target, :event_created, :event_shared, :question]) }
  scope :post_type_account_media, -> { where(post_type: [:default, :account_avatar, :account_banner]) }
  scope :post_type_distribute_feed, -> { where(post_type: [:account_avatar, :account_banner, :watch, :moment, :target, :livestream, :question, :default]) }
  scope :no_post_in_group_or_page_or_event, -> { where(page_id: nil, group_id: nil, event_id: nil, project_id: nil, course_id: nil, product_id: nil) }
  scope :without_reblogs, -> { where('statuses.reblog_of_id IS NULL') }
  scope :with_public_visibility, -> { where(visibility: :public) }
  scope :without_scheduled, -> { where.not(visibility: :scheduled) }
  scope :without_pending, -> { where.not(visibility: :pending) }
  scope :without_rejected, -> { where.not(visibility: :rejected) }
  scope :tagged_with, ->(tag_ids) { joins(:statuses_tags).where(statuses_tags: { tag_id: tag_ids }) }
  scope :in_chosen_languages, ->(account) { where(language: nil).or where(language: account.chosen_languages) }
  scope :excluding_silenced_accounts, -> { left_outer_joins(:account).where(accounts: { silenced_at: nil }) }
  scope :including_silenced_accounts, -> { left_outer_joins(:account).where.not(accounts: { silenced_at: nil }) }
  scope :not_excluded_by_account, ->(account) { where.not(account_id: account.excluded_from_timeline_account_ids) }
  scope :not_domain_blocked_by_account, ->(account) { account.excluded_from_timeline_domains.blank? ? left_outer_joins(:account) : left_outer_joins(:account).where('accounts.domain IS NULL OR accounts.domain NOT IN (?)', account.excluded_from_timeline_domains) }
  scope :tagged_with_all, ->(tag_ids) {
    Array(tag_ids).reduce(self) do |result, id|
      result.joins("INNER JOIN statuses_tags t#{id} ON t#{id}.status_id = statuses.id AND t#{id}.tag_id = #{id}")
    end
  }
  scope :tagged_with_none, ->(tag_ids) {
    Array(tag_ids).reduce(self) do |result, id|
      result.joins("LEFT OUTER JOIN statuses_tags t#{id} ON t#{id}.status_id = statuses.id AND t#{id}.tag_id = #{id}")
            .where("t#{id}.tag_id IS NULL")
    end
  }
  scope :since, ->(timestamp) {
    # All records that have been created since a certain timestamp
    # This uses the `id` column instead of `created_at`, because it's much faster.
    where(id: Mastodon::Snowflake.id_at(timestamp)..Float::INFINITY)
  }

  scope :without_hidden, -> { where(hidden: false) }

  scope :without_blocked_page, ->(account_id) {
    where(page_id: nil).or(
      where.not(page_id: BlockPage.where(account_id: account_id).select(:page_id))
           .where.not(page_id: PageBlock.where(target_account_id: account_id).select(:page_id))
    )
  }

  scope :without_blocked_account, ->(account) {
    where.not(account_id: account.excluded_from_timeline_account_ids)
  }

  pg_search_scope :search_by_text, against: :text, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  scope :with_post_type_moment, -> { where(post_type: :moment) }
  scope :with_post_type_watch, -> { where(post_type: :watch) }
  scope :limited_comments, lambda { limit(1) }

  def self.comment_associated
    [:comment_stat,
     :comment_attachments,
     :comment_tags,
     account: [:account_setting, avatar_media: [:frame]],
     page_owner: [:avatar_media]]
  end

  def self.favourite_associated
    [page: [:avatar_media], account: [:avatar_media]]
  end

  def self.reblog_associated
    [
      :mentions,
      :ordered_mentions, # bài post có gắn mention bạn bè
      :status_background, # bài post có background
      :tags, # bài post có hastag
      :target_account, # bài post gắn lên tường người khác
      :album, # bài post nằm trong album của user
      :event, # bài post nằm trong event
      :project, # bài post nằm trong project
      :status_stat,
      :status_tag_with_includes, # bài post có gắn mentions
      :place, # bài post check in
      thread: [:status_stat, thread: [:status_stat]], # comment
      shared_event: [:banner], # bài post share event
      shared_project: [:banner, :page_owner], # bài post share project
      shared_recruit: [:banner], # bài post share tin tuyển dụng
      shared_music: [:banner, :media, page_owner: [:avatar_media]], # bài post share music
      life_event: [:life_event_category, partner: [:avatar_media], account: [:avatar_media], place: [:avatar_attachment]], # bài post  sự kiện trong đời
      status_activity: [:parent], # bài post gắn hoạt động
      series: [], # bài post nằm trong series trong page
      group: [:banner], # bài post nằm trong group
      account: [:account_setting, avatar_media: [:frame]],
      page: [:avatar_media], # bài post nằm trong page
      event: [:banner], # bài post nằm trong event
      page_owner: [:avatar_media], # bài post được đăng với vai trò page
      tagable_page: [:avatar_media], # bài post gắn hoạt động với địa điểm
      media_attachments: [:frame, status_media: [:status_stat]], # bài post có ảnh
    ]
  end

  @cache_associated = reblog_associated + [
    reblog: reblog_associated,
    highly_rated_replies: comment_associated,
    ordered_favourites: favourite_associated,
  ]

  delegate :domain, to: :account, prefix: true

  REAL_TIME_WINDOW = 6.hours

  def searchable_by(preloaded = nil)
    ids = []

    ids << account_id if local?
    if preloaded.nil?
      ids += mentions.where(account: Account.local, silent: false).pluck(:account_id)
      ids += status_tags.where(entity_type: Account.name, silent: false).pluck(:entity_id)
      ids += favourites.where(account: Account.local).pluck(:account_id)
      ids += reblogs.where(account: Account.local).pluck(:account_id)
      ids += bookmarks.where(account: Account.local).pluck(:account_id)
    else
      ids += preloaded.mentions[id] || []
      ids += preloaded.status_tags[id] || []
      ids += preloaded.favourites[id] || []
      ids += preloaded.reblogs[id] || []
      ids += preloaded.bookmarks[id] || []
    end

    ids.uniq
  end

  def reply?
    !in_reply_to_id.nil? || attributes['reply']
  end

  def local?
    attributes['local'] || uri.nil?
  end

  def moment?
    in_reply_to_id.nil? && post_type == 'moment' && account.account_stat.moments_count > 30 && account.push_gorse?
  end

  def in_reply_to_local_account?
    reply? && thread&.account&.local?
  end

  def reblog?
    !reblog_of_id.nil?
  end

  def share?
    !shared_page_id.nil? || !shared_group_id.nil? || !shared_event_id.nil? || !shared_project_id.nil? || !shared_recruit_id.nil? || !shared_course_id.nil? || !shared_product_id.nil? || !shared_music_id.nil? || !share_product_or_course.nil?
  end

  def status_activity?
    !status_activity_id.nil?
  end

  def status_question?
    !status_question_id.nil?
  end

  def place?
    !place_id.nil?
  end

  def life_event?
    life_event.present?
  end

  def mentions?
    mentions.present?
  end

  def status_tags?
    status_tags.present?
  end

  def status_target?
    !status_target_id.nil?
  end

  def page?
    !page_id.nil?
  end

  def group?
    !group_id.nil?
  end

  def event?
    !event_id.nil?
  end

  def project?
    !project_id.nil?
  end

  def course?
    !course_id.nil?
  end

  def shared_event?
    !shared_event_id.nil?
  end

  def shared_project?
    !shared_project_id.nil?
  end

  def shared_course?
    !shared_course_id.nil?
  end

  def event_shared_or_created?
    %w(event_shared event_created).include?(post_type)
  end

  def within_realtime_window?
    created_at >= REAL_TIME_WINDOW.ago
  end

  def verb
    if destroyed?
      :delete
    else
      reblog? ? :share : :post
    end
  end

  def object_type
    reply? ? :comment : :note
  end

  def proper
    reblog? ? reblog : self
  end

  def content
    # proper.text
    text
  end

  def target
    reblog
  end

  def preview_card
    preview_cards.first
  end

  def hidden?
    !distributable?
  end

  def distributable?
    public_visibility? || friend_visibility?
  end

  alias sign? distributable?

  def with_media?
    media_attachments.any?
  end

  def with_post_type_media?
    media_attachments.any? || post_type == 'media'
  end

  def post_type_moment?
    post_type == 'moment'
  end

  def with_extra_body?
    if extra_body.instance_of?(String)
      !JSON.parse(extra_body).presence.nil?
    else
      !extra_body.presence.nil?
    end
  end

  def non_sensitive_with_media?
    !sensitive? && with_media?
  end

  def reported?
    @reported ||= Report.where(target_account: account).unresolved.where('? = ANY(status_ids)', id).exists?
  end

  def emojis
    return @emojis if defined?(@emojis)

    fields  = [spoiler_text, text]
    fields += preloadable_poll.options unless preloadable_poll.nil?

    @emojis = CustomEmoji.from_text(fields.join(' '), account.domain)
  end

  def replies_count
    status_stat&.replies_count || 0
  end

  def commenters_count
    status_stat&.commenters_count || 0
  end

  def reblogers_count
    status_stat&.reblogers_count || 0
  end

  def replies_total
    status_stat&.replies_total || 0
  end

  def reblogs_count
    status_stat&.reblogs_count || 0
  end

  def favourites_count
    status_stat&.favourites_count || 0
  end

  def custom_likes_count
    status_stat&.custom_likes_count || 0
  end

  def custom_hahas_count
    status_stat&.custom_hahas_count || 0
  end

  def custom_angrys_count
    status_stat&.custom_angrys_count || 0
  end

  def custom_loves_count
    status_stat&.custom_loves_count || 0
  end

  def custom_sads_count
    status_stat&.custom_sads_count || 0
  end

  def custom_wows_count
    status_stat&.custom_wows_count || 0
  end

  def custom_yays_count
    status_stat&.custom_yays_count || 0
  end

  # def custom_comment_count
  #   status_stat&.custom_comment_count || 0
  # end

  def increment_count!(key)
    update_status_stat!(key => public_send(key) + 1)
  end

  def decrement_count!(key, value = 1)
    update_status_stat!(key => [public_send(key) - value, 0].max)
  end

  def impressions
    status_stat&.impressions || 0
  end

  def people_reached
    status_stat&.people_reached || 0
  end

  def engagement
    status_stat&.engagement || 0
  end

  def link_clicks
    status_stat&.link_clicks || 0
  end

  def view_3s
    status_stat&.view_3s || 0
  end

  def view_60s
    status_stat&.view_60s || 0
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

  after_create_commit  :increment_counter_caches
  after_destroy_commit :decrement_counter_caches
  # Đã chuyển vào worker
  # after_destroy_commit :delete_gorse
  # after_destroy_commit :update_cache

  # after_create_commit :store_uri, if: :local?
  after_create_commit :update_statistics, if: :local?

  around_create Mastodon::Snowflake::Callbacks

  before_validation :prepare_contents, if: :local?
  before_validation :set_reblog
  before_validation :set_visibility
  before_validation :set_conversation
  before_validation :set_local

  after_create :set_poll_id
  after_create :set_status_target_id
  after_create :set_status_question_id
  # after_create :kafka_distribution
  after_commit :update_account_moment_suggestion, if: :moment?
  after_commit :update_cache
  class << self
    def search_for(term, limit = 25, offset = 0, _options = {})
      Status.matching(:text, :contains, term)
            .merge(Status.without_replies)
            .where(visibility: :public)
            .order(created_at: :desc)
            .limit(limit)
            .offset(offset)
    end

    def selectable_visibilities
      visibilities.keys - %w(direct limited)
    end

    def favourites_map(status_ids, account_id)
      Favourite.select('status_id').where(status_id: status_ids).where(account_id: account_id).each_with_object({}) { |f, h| h[f.status_id] = true }
    end

    def reactions_map(status_ids, account_id)
      Favourite.select('status_id', 'custom_vote_type').where(status_id: status_ids).where(account_id: account_id, page_id: nil).each_with_object({}) { |f, h| h[f.status_id] = f.custom_vote_type }
    end

    def bookmarks_map(status_ids, account_id)
      Bookmark.select('entity_id').where(entity_id: status_ids, entity_type: 'Status').where(account_id: account_id).map { |f| [f.entity_id, true] }.to_h
    end

    def reblogs_map(status_ids, account_id)
      unscoped.select('reblog_of_id').where(reblog_of_id: status_ids).where(account_id: account_id).each_with_object({}) { |s, h| h[s.reblog_of_id] = true }
    end

    def mutes_map(conversation_ids, account_id)
      ConversationMute.select('conversation_id').where(conversation_id: conversation_ids).where(account_id: account_id).each_with_object({}) { |m, h| h[m.conversation_id] = true }
    end

    def pins_map(status_ids, account_id)
      StatusPin.select('status_id').where(status_id: status_ids).where(account_id: account_id).each_with_object({}) { |p, h| h[p.status_id] = true }
    end

    def notifications_map(status_ids, account_id)
      AllowNotificationPost.select('status_id').where(status_id: status_ids).where(account_id: account_id, allow: true).each_with_object({}) { |p, h| h[p.status_id] = true }
    end

    def reload_stale_associations!(cached_items)
      account_ids = []

      cached_items.each do |item|
        account_ids << item.account_id
        account_ids << item.reblog.account_id if item.reblog? && !item.reblog.nil?
      end

      account_ids.uniq!

      return if account_ids.empty?

      accounts = Account.where(id: account_ids).includes(:account_stat, :user).index_by(&:id)

      # cached_items.each do |item|
      #   item.association(:status_tags).reload
      #   item.association(:life_event).reload
      # end
    end

    def permitted_for(target_account, account)
      visibility = [:public]

      if account.nil?
        where(visibility: visibility)
      elsif target_account.blocking?(account) || (account.domain.present? && target_account.domain_blocking?(account.domain)) # get rid of blocked peeps
        none
      elsif account.id == target_account.id # author can see own stuff
        all
      else
        # followers can see followers-only stuff, but also things they are mentioned in.
        # non-followers can see everything that isn't private/direct, but can see stuff they are mentioned in.
        visibility.push(:friend) if account.friends?(target_account)

        # scope = left_outer_joins(:reblog)

        where(visibility: visibility)
        #  .or(scope.where(id: account.mentions.select(:status_id)))
        #  .merge(scope.where(reblog_of_id: nil).or(scope.where.not(reblogs_statuses: { account_id: account.excluded_from_timeline_account_ids })))
      end
    end

    def from_text(text)
      return [] if text.blank?

      text.scan(FetchLinkCardService::URL_PATTERN).map(&:second).uniq.filter_map do |url|
        status = if TagManager.instance.local_url?(url)
                   ActivityPub::TagManager.instance.uri_to_resource(url, Status)
                 else
                   EntityCache.instance.status(url)
                 end

        status&.distributable? ? status : nil
      end
    end
  end

  def status_stat
    super || build_status_stat
  end

  def off_comment?(current_account, page_owner_id = nil, page_relationships = nil, account_relationships = nil)
    if group?
      off_comment
    else
      if page_id.nil?
        return false if current_account.id == account.id
        if comment_moderation == 'friend' && !current_account.friends?(account)
          return true
        end
        if account_relationships.nil?
          account_relationships = AccountRelationshipsPresenter.new([account.id], current_account.id)
        end

        mutual_friend_count = account_relationships.mutual_friend_count[account.id] || 0
        if account.account_setting&.public_post_comment == 'friend_of_friend' && (!current_account.friends?(account.id) || mutual_friend_count.zero?)
          return true
        end

        if account.account_setting&.public_post_comment == 'friend' && !current_account.friends?(account.id)
          return true
        end

      else
        return false if page_relationships && (page_relationships.admin_page[page_id] || page_relationships.moderator_page[page_id])
        if page_relationships.nil? && page&.page_accounts&.where(account_id: current_account.id, role: :admin)&.exists?
          return false
        end
        if comment_moderation == 'follow' && page.page_likes.where(account: current_account, created_at: Time.zone.at(0)..1.day.ago).blank?
          return true
        end
      end
      if page_owner_id.blank? && comment_moderation == 'tag' && !(mentions.where(account_id: current_account.id).exists? || status_tags.where(entity_id: current_account.id).exists?)
        return true
      end
      if page_owner_id.present? && comment_moderation == 'tag' && status_tags.present? && status_tags.where(entity_type: 'Page', entity_id: page_owner_id).blank?
        return true
      end
    end
    false
  end

  def friend_and_follow_scope
    if friend_visibility?
      account.friends_for_local_distribution
    else
      account.followers_for_local_distribution
    end
  end

  # Handling distribution of ineligible statuses

  def creator_identity_verified?
    if page_id.present?
      page.identity_verification
    else
      !(account&.identity_verification != true)
    end
  end

  def distribution_status?
    return false if event_id.present? || product_id.present? || course_id.present?
    return false if post_category_id == Status::CATEGORY_DOC_HAI
    return false if private_visibility?
    return false if rejected_visibility?
    return false if processing.to_s != 'done'
    return false if ((text&.length&.< 50) && status_background_id.nil?) && !with_media? && !reply? && !mentions? && !status_tags? && !status_activity? && !life_event? && !place? && !with_extra_body? && !status_target? && !status_question?
    true
  end

  def push_gorse?
    return false unless [:default, :moment, :watch].include? post_type.to_sym
    return false if friend_visibility?
    return false if group?
    return false if !target_account_id.nil? && account_id != target_account_id

    array_share_id = [shared_course_id, shared_page_id, shared_group_id, shared_event_id, shared_project_id, shared_recruit_id, shared_music_id, shared_product_id].compact!
    return false if array_share_id.present?

    return false if life_event?

    return false if (text.length < 50 && status_background_id.nil?) && !with_media? && !reply? && !with_extra_body?

    true
  end

  def push_content_service(categories, labels)
    Rails.logger.debug "Delivering externalId #{id} to content management service"
    ContentManagementProducer.call("externalId": id.to_s,
                                   "source": { id: page_owner_id&.to_s || account_id&.to_s, name: page_owner_id.present? ? page_owner.title : account.display_name, type: page_owner_id.present? ? 'Page' : 'Account' },
                                   "categories": [post_type] + categories,
                                   "labels": labels,
                                   "sourceVerification": creator_identity_verified? ? 'verified' : 'unverified')
  end

  def push_recommendation
    command = if reblog_of_id
                if reblog&.page_id.present?
                  owner = 'page'
                  owner_id = reblog&.page_id
                else
                  owner = 'user'
                  owner_id = reblog&.account_id
                end
                data = {
                  'id' => id,
                  'post_type' => post_type,
                  'account_id' => account_id,
                  'page_id' => page_id,
                  'group_id' => group_id,
                  'reblog_of_id' => reblog_of_id,
                  'reblog_owner' => owner,
                  'reblog_owner_id' => owner_id,
                  'reblog_page_id' => reblog&.page_id,
                  'reblog_group_id' => reblog&.group_id,
                  'reblog_post_type' => reblog&.post_type,
                  'created_at' => created_at,
                  'reblog_visibility' => reblog&.visibility,
                  'visibility' => visibility,
                }
                FriendSuggestProducer.call(account_id, reblog_of_id, reblog.post_type, status.page_owner_id || status.account_id) if reblog.group_id.nil? && reblog&.visibility == 'public'
                'share'
              # elsif in_reply_to_id && thread.in_reply_to_id.nil? && thread.distribution_status?
              #   if thread&.page_id.present?
              #     owner = 'page'
              #     owner_id = thread&.page_id
              #   else
              #     owner = 'user'
              #     owner_id = thread&.account_id
              #   end
              #   data = {
              #     'account_id' => account_id,
              #     'in_reply_to_id' => in_reply_to_id,
              #     'thread_owner' => owner,
              #     'thread_owner_id' => owner_id,
              #     'thread_post_type' => thread&.post_type,
              #     'created_at' => created_at,
              #     'thread_visibility' => thread&.visibility,
              #   }
              #   FriendSuggestProducer.call(account_id, in_reply_to_id, thread.post_type) if thread.page_id.nil? && thread.group_id.nil? && thread&.visibility == 'public'
              #   'comment'
              elsif in_reply_to_id.nil?
                data = slice(:id, :account_id, :page_id, :group_id, :post_type, :visibility, :created_at)
                count = if page_id.present?
                          page&.statuses_count
                        elsif group_id.present?
                          group&.statuses_count
                        else
                          account&.account_stat&.statuses_count
                        end
                data['count'] = count || 0
                'create_article'
              end
    ArticleProducer.call({
                           command: command,
                           department: 'user_post_status',
                           data: [data],
                           page_id: page_id,
                           sender: account_id,
                           group_private: group&.is_private ? true : false,
                           categories: [post_category&.name].compact,
                           labels: related_category,
                         })
    Rails.cache.write("statuses/#{id}", Status.with_includes.find(id), expires_in: ENV.fetch('POST_CACHE_DURATION', 12.hours))
  end

  def update_cache
    Rails.cache.delete("statuses/#{id}")
  end

  def delete_gorse
    ArticleProducer.call({
                           command: 'delete_article',
                           data: [slice(:id, :account_id, :page_id, :group_id, :post_type, :visibility)],
                           sender: account_id,
                         })
  end

  private

  def update_status_stat!(attrs)
    return if marked_for_destruction? || destroyed?

    status_stat.update(attrs)
  end

  def store_uri
    update_column(:uri, ActivityPub::TagManager.instance.uri_for(self)) if uri.nil?
  end

  def prepare_contents
    text&.strip!
    spoiler_text&.strip!
  end

  def set_reblog
    self.reblog = reblog.reblog if reblog? && reblog.reblog?
  end

  def set_poll_id
    update_column(:poll_id, poll.id) unless poll.nil?
  end

  def set_status_target_id
    update_column(:status_target_id, status_target.id) unless status_target.nil?
  end

  def set_status_question_id
    update_column(:status_question_id, status_question.id) unless status_question.nil?
  end

  def update_account_moment_suggestion
    EntityProducer.call({ account: account_id, entity_id: account_id, entity_type: 'user_moment', action: 'create' })
    # AccountMomentSuggestionService.new.call(account)    //chuyển sang dùng gorse
  end

  def kafka_distribution
    # DistributionProducer.call({ status_id: id })
  end

  def set_visibility
    self.visibility = reblog.visibility if reblog? && visibility.nil?
    self.visibility = (account.locked? ? :private : :public) if visibility.nil?
    self.sensitive  = false if sensitive.nil?
  end

  def set_conversation
    # self.thread = thread.reblog if thread&.reblog?

    self.reply = !(in_reply_to_id.nil? && thread.nil?) unless reply

    if reply? && !thread.nil?
      self.in_reply_to_account_id = carried_over_reply_to_account_id
      self.conversation_id        = thread.conversation_id if conversation_id.nil?
    elsif conversation_id.nil?
      self.conversation = Conversation.new
    end
  end

  def carried_over_reply_to_account_id
    if thread.account_id == account_id && thread.reply?
      thread.in_reply_to_account_id
    else
      thread.account_id
    end
  end

  def set_local
    self.local = account.local?
  end

  def update_statistics
    return unless distributable?

    ActivityTracker.increment('activity:statuses:local')
  end

  def increment_counter_caches
    return if direct_visibility?

    page&.increment(:statuses_count) if page? && post_type != 'media'
    page&.increment(:moments_count) if page? && post_type == 'moment'
    page&.increment(:watches_count) if page? && post_type == 'watch'
    page.update(last_status_at: Time.now.utc) if page?

    group&.increment(:statuses_count) if group?
    group&.increment(:moments_count) if group? && post_type == 'moment'
    group&.increment(:group_pending_statuses_count) if group?
    group.update(last_status_at: Time.now.utc) if group?

    event.increment!('statuses_count') if event?
    shared_event.increment!('shares_count') if shared_event?

    project.increment!('statuses_count') if project? && post_type == 'default'
    shared_project.increment!('shares_count') if shared_project?

    # shared_course.increment!('shares_count') if shared_course?

    account&.increment_count!(:statuses_count)

    account&.increment_count!(:moments_count) if post_type == 'moment' && !group? && !page?

    reblog&.increment_count!(:reblogs_count) if reblog?

    reblog&.increment_count!(:reblogers_count) if reblog? && !Status.where(reblog_of_id: reblog.id, account_id: account_id).where.not(id: id).exists?

    thread&.increment_count!(:replies_count) if in_reply_to_id && distributable?
    thread&.increment_count!(:replies_total)
    thread&.thread&.increment_count!(:replies_total)
    parent = thread&.thread || thread

    parent&.increment_count!(:commenters_count) if parent && !Status.where(in_reply_to_id: parent.id, account_id: account_id).where.not(id: id).exists?
    update(share_status_account_id: share_status_account, share_status_page_id: share_status_page)
  end

  def decrement_counter_caches
    page&.decrement(:statuses_count) if page?

    page&.decrement(:watches_count) if page? && post_type == 'watch'
    page&.decrement(:moments_count) if page? && post_type == 'moment'

    group&.decrement(:statuses_count)  if group?
    event&.decrement(:statuses_count)  if event?

    account&.account_stat&.decrement!(:statuses_count)
    status_stat&.decrement!(:replies_total)
    status_stat&.decrement!(:replies_count)
    thread&.decrement_count!(:replies_count) if in_reply_to_id && distributable?
    thread&.decrement_count!(:replies_total)

    reblog&.decrement_count!(:reblogers_count) if reblog? && !Status.where(reblog_of_id: reblog.id, account_id: account_id).where.not(id: id).exists?
    parent = thread&.thread || thread
    parent&.decrement_count!(:commenters_count) if parent && !Status.where(in_reply_to_id: parent.id, account_id: account_id).where.not(id: id).exists?
  end

  def unlink_from_conversations
    return unless direct_visibility?

    mentioned_accounts = (association(:mentions).loaded? ? mentions : mentions.includes(:account)).map(&:account)
    inbox_owners       = mentioned_accounts.select(&:local?) + (account.local? ? [account] : [])

    inbox_owners.each do |inbox_owner|
      AccountConversation.remove_status(inbox_owner, self)
    end
  end

  def set_backdated_time_value
    if backdated_time.nil?
      now = created_at || Time.now.utc
      self.backdated_time = now
    end
    self.backdated_timestamp = Mastodon::Snowflake.id_at(backdated_time.to_i)
  end

  def share_status_account
    return event.account_id if event_id.present?
    return shared_event.account_id if shared_event.present?
    return shared_recruit.account_id if shared_recruit.present?
    return project.account_id if project_id.present?
    return shared_project.account_id if shared_project.present?
    if share_product_or_course.present? && share_product_or_course['entity_type'] == 'Course'
      return share_product_or_course['account_id']
    end
    reblog.account_id if reblog_of_id.present?
  end

  def share_status_page
    return event.page_id if event_id.present?
    return shared_event.page_id if shared_event.present?
    return shared_recruit.page_id if shared_recruit.present?
    return project.page_id if project_id.present?
    return shared_project.page_owner_id if shared_project.present?
    return reblog.page_owner_id if reblog.present? && reblog.present?
    if share_product_or_course.present? && share_product_or_course['entity_type'] == 'Course'
      share_product_or_course['page_owner_id']
    end
  end
end
