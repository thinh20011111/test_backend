# == Schema Information
#
# Table name: events
#
#  id                          :bigint(8)        not null, primary key
#  account_id                  :bigint(8)        not null
#  page_id                     :bigint(8)
#  group_id                    :bigint(8)
#  event_category_id           :bigint(8)
#  category_id                 :bigint(8)
#  banner_id                   :bigint(8)
#  title                       :string           not null
#  description                 :text             not null
#  event_type                  :string           not null
#  visibility                  :integer          default("public"), not null
#  users_interested_count      :integer          default(0)
#  users_going_count           :integer          default(0)
#  users_maybe_count           :integer          default(0)
#  start_time                  :datetime
#  end_time                    :datetime
#  requirement                 :text
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  address                     :text
#  statuses_count              :integer          default(0)
#  page_owner_id               :bigint(8)
#  shared_event_to_group_count :integer          default(0)
#  shares_count                :bigint(8)        default(0)
#  deleted_at                  :datetime
#  status                      :string           default("active")
#  complain_id                 :bigint(8)
#  report_violation_id         :bigint(8)
#  location                    :jsonb
#
class Event < ApplicationRecord
  after_create :association_page_or_group
  include EventInteractions
  include Cacheable
  include Discard::Model
  include PgSearch::Model
  include Paginable
  include Redisable

  self.discard_column = :deleted_at

  enum visibility: [:public, :friend, :private], _suffix: :visibility
  enum status: {
    active: 'active',
    suggestion: 'suggestion',
    locked: 'locked',
  }, _suffix: :status
  enum event_type: {
    offline: 'offline',
    class: 'class',
    life_event: 'life_event',
  }, _suffix: :event_type
  scope :search_by_title, ->(keyword) {
    return all if keyword.blank?

    # Bỏ dấu tiếng Việt
    normalized_keyword = I18n.transliterate(keyword)

    # Lấy các từ an toàn (chỉ lấy ký tự a-z, A-Z, 0-9, bỏ ký tự đặc biệt)
    sanitized_words = normalized_keyword.scan(/\w+/)

    return all if sanitized_words.empty?

    # Ghép lại chuỗi tsquery
    tsquery = sanitized_words
              .map { |word| "#{ActiveRecord::Base.connection.quote_string(word)}:*" }
              .join(' & ')

    # Tính rank để sắp xếp theo độ khớp
    rank_expression = <<~SQL.squish
      ts_rank(
        to_tsvector('simple', unaccent(coalesce(events.title, ''))),
        to_tsquery('simple', '#{tsquery}')
      )
    SQL

    where(
      "to_tsvector('simple', unaccent(coalesce(events.title, ''))) @@ to_tsquery('simple', ?)",
      tsquery
    ).select("events.*, #{rank_expression} AS rank")
  }
  scope :without_blocked_page, ->(account_id) {
    where.not(page_id: BlockPage.where(account_id: account_id).select(:page_id))
         .where.not(page_id: PageBlock.where(target_account_id: account_id).select(:page_id))
  }

  scope :past_events, -> {
    current_time = Time.zone.now
    where(
      '(end_time IS NOT NULL AND end_time < ?) OR (end_time IS NULL AND start_time < ?)',
      current_time, current_time
    )
  }

  scope :without_blocked_account, ->(account) {
    where.not(account_id: account.excluded_from_timeline_account_ids)
  }

  attr_accessor :score

  validates :start_time, presence: true

  validates :users_going_count, numericality: { greater_than_or_equal_to: 0 }
  validates :users_maybe_count, numericality: { greater_than_or_equal_to: 0 }
  validates :users_interested_count, numericality: { greater_than_or_equal_to: 0 }

  belongs_to :account
  belongs_to :page, optional: true
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true
  belongs_to :group, optional: true
  belongs_to :event_category, optional: true
  belongs_to :category, optional: true

  belongs_to :banner_status, class_name: 'Status', foreign_key: 'banner_id', optional: true
  has_one :banner, through: :banner_status

  has_many :event_accounts, dependent: :destroy
  has_many :event_hosts, dependent: :destroy
  has_many :accounts, through: :event_accounts

  has_many :event_pages, dependent: :destroy
  has_many :pages, through: :event_pages

  has_many :event_groups, dependent: :destroy
  has_many :groups, through: :event_groups

  has_many :statuses

  has_many :event_invitations, dependent: :destroy
  has_many :event_invitation_hosts, dependent: :destroy
  has_many :report_violations, -> { where(entity_type: 'Event') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Event') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true

  cache_associated :banner_status,
                   :category,
                   :group,
                   :page,
                   :account,
                   :event_category,
                   banner: [status_media: [:status_stat]]

  # def suggest_accounts
  #   ActiveModel::SerializableResource.new(accounts.order(id: :desc).limit(3), each_serializer: REST::AccountSerializer)
  # end

  has_many :groups
  has_many :pages

  after_commit :update_suggestion, if: :saved_change_to_start_time_or_status?

  def update_suggestion
    if (end_time.nil? || (end_time && end_time > Time.zone.now)) && status == 'suggestion' && visibility.to_sym == :public
      EventSuggestionService.new.call(self)
    end
  end

  def association_page_or_group
    if page_id
      EventPage.create(page_id: page_id, event_id: id)
    end
    if group_id
      EventGroup.create(group_id: group_id, event_id: id)
    end
    RemovalEventDistributionWorker.perform_at(end_time, id)
  end

  # before_save :set_field_geometry, if: :will_save_change_to_location?

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end

  def saved_change_to_start_time_or_status?
    saved_change_to_start_time? || saved_change_to_status?
  end
end
