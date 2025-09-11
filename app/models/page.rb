# == Schema Information
#
# Table name: pages
#
#  id                         :bigint(8)        not null, primary key
#  account_id                 :bigint(8)
#  banner_id                  :bigint(8)
#  avatar_id                  :bigint(8)
#  title                      :string           not null
#  description                :text
#  like_count                 :integer          default(0)
#  follow_count               :integer          default(0)
#  rating                     :float            default(0.0)
#  review_count               :integer          default(0)
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  email                      :string
#  phone_number               :string
#  whatsapp_number            :string
#  website                    :string
#  policy_link                :string
#  impressum                  :text
#  products                   :text
#  addition_information       :text
#  monitored_keywords         :string           default([]), is an Array
#  is_published               :boolean          default(TRUE)
#  hours_type                 :string
#  schedule                   :jsonb
#  temporary_hours_status     :string
#  differently_open_offerings :jsonb
#  button_key                 :string
#  button_value               :jsonb
#  username                   :string
#  last_status_at             :datetime         default(Tue, 09 Aug 2022 10:39:16.369291000 +07 +07:00)
#  statuses_count             :integer          default(0)
#  zip                        :string
#  address                    :text
#  country_code               :string
#  rank                       :string
#  total_score                :string
#  state                      :string
#  city                       :string
#  street                     :string
#  avatar_url                 :string
#  place_id                   :string
#  avatar_attachment_id       :bigint(8)
#  earn_money                 :boolean          default(FALSE)
#  province_id                :bigint(8)
#  rating_product_count       :integer          default(0)
#  is_place                   :boolean          default(FALSE)
#  moments_count              :bigint(8)        default(0)
#  district_id                :bigint(8)
#  ward_id                    :bigint(8)
#  identity_verification      :boolean          default(FALSE)
#  certified                  :boolean          default(FALSE)
#  products_count             :integer          default(0)
#  page_type                  :string
#  page_purpose               :string
#  page_status_alerts_count   :integer          default(0)
#  count_approval_products    :integer          default(0)
#  approval_time              :datetime
#  count_return_products      :integer          default(0)
#  pending_identity           :boolean          default(FALSE)
#  relationship               :string
#  employee_id                :bigint(8)
#  status                     :string           default("active")
#  request_at                 :datetime
#  shop_mall                  :boolean          default(FALSE)
#  count_report               :integer          default(0)
#  account_approve_id         :bigint(8)
#  job_worker_id              :string
#  report_violation_id        :bigint(8)
#  last_distribution_at       :datetime
#  complain_id                :bigint(8)
#  location                   :jsonb
#  watches_count              :bigint(8)        default(0)
#  status_new                 :integer
#
class Page < ApplicationRecord
  USERNAME_RE = /\A[\w]+(\.[\w]+)*\z/i
  include PageInteractions
  include Paginable
  include Cacheable
  include PgSearch::Model
  include AccountSync
  include AttachmentLinkedConcern
  include RoutingHelper
  # include Chewy::Document
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  validates :title, presence: true, length: { minimum: 2, maximum: 75 }, if: :will_save_change_to_title?
  validates :username, uniqueness: true, allow_blank: true
  validates :username, format: { with: /\A#{USERNAME_RE}\z/i }, if: -> { will_save_change_to_username? }
  validates :address, length: { maximum: 1024 }
  enum temporary_hours_status: {
    DIFFERENTLY_OPEN: 'DIFFERENTLY_OPEN',
    TEMPORARILY_CLOSED: 'TEMPORARILY_CLOSED',
    OPERATING_AS_USUAL: 'OPERATING_AS_USUAL',
  }

  enum hours_type: {
    NO_HOURS_AVAILABLE: 'NO_HOURS_AVAILABLE',
    ALWAYS_OPEN: 'ALWAYS_OPEN',
    CLOSED: 'CLOSED',
    WEEKLY: 'WEEKLY',
  }

  enum button_key: {
    follow: 'FOLLOW',
    messenger: 'MESSENGER',
    register: 'REGISTER',
    about: 'ABOUT',
  }

  enum page_type: {
    personal: 'personal',
    business: 'business',
  }

  enum page_purpose: {
    sell_courses: 'sell_courses',
    sell_products: 'sell_products',
    page_content: 'page_content',
  }

  enum relationship: {
    lead: 'Lead',
    qualifying: 'Qualifying',
    prospect: 'Prospect',
    opportunity: 'Opportunity',
    key_account: 'Key Account',
    sales_push: 'Sales Push',
    inactive: 'Inactive',
  }

  enum status: {
    active: 'active',
    pending: 'pending',
    wait_close: 'wait_close', # status for violation
    locked: 'locked',
    closed: 'closed', # status for violation
  }

  attr_accessor :score

  scope :without_blocked_page, ->(account_id) {
    where.not(id: BlockPage.where(account_id: account_id).select(:page_id))
         .where.not(id: PageBlock.where(target_account_id: account_id).select(:page_id))
  }

  scope :without_liked_or_followed_page, ->(account_id) {
    where.not(id: PageLike.where(account_id: account_id).select(:page_id)).where.not(id: PageFollow.where(account_id: account_id).select(:page_id))
  }

  scope :list_blocks, ->(account_id) {
    where(id: PageBlock.where(target_account_id: account_id).select(:page_id)).or(where(id: BlockPage.where(account_id: account_id).select(:page_id))).select(:id)
  }

  belongs_to :account, optional: true
  belongs_to :employee, class_name: 'Account', foreign_key: 'employee_id', optional: true

  belongs_to :banner_status, class_name: 'Status', foreign_key: 'banner_id', optional: true
  has_one :banner, through: :banner_status
  belongs_to :province, class_name: 'Province', foreign_key: 'province_id', optional: true
  belongs_to :district, class_name: 'District', foreign_key: 'district_id', optional: true
  belongs_to :ward, class_name: 'Ward', foreign_key: 'ward_id', optional: true
  belongs_to :avatar_status, class_name: 'Status', foreign_key: 'avatar_id', optional: true
  belongs_to :avatar_attachment, class_name: 'MediaAttachment', foreign_key: 'avatar_attachment_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true
  has_one :avatar_media, through: :avatar_status, dependent: :destroy
  has_one :page_setting, dependent: :destroy
  has_one :page_setting_notification, dependent: :destroy
  has_one :distribution, as: :entity, dependent: :destroy
  has_one :request_change_title_page
  has_one :page_identity_verification

  has_many :page_accounts
  has_many :accounts, through: :page_accounts
  has_many :statuses
  has_many :favourites, through: :statuses
  has_many :page_feedbacks, dependent: :destroy
  has_many :albums, dependent: :destroy
  has_many :page_blocks, dependent: :destroy
  has_many :block_pages, dependent: :destroy

  has_many :page_groups, dependent: :destroy
  has_many :groups, through: :page_groups

  has_many :page_invitation_follows, dependent: :destroy
  has_many :page_invitations, dependent: :destroy

  has_many :page_likes, dependent: :destroy
  has_many :page_follows, dependent: :destroy

  has_many :account_likes, source: :account, through: :page_likes, dependent: :destroy
  has_many :account_follows, source: :account, through: :page_follows, dependent: :destroy

  has_many :event_pages, dependent: :destroy
  has_many :events, foreign_key: 'page_owner_id', dependent: :destroy
  has_many :project_pages, dependent: :destroy
  has_many :projects, through: :event_pages
  has_many :page_status_alerts, dependent: :destroy
  has_many :series, dependent: :destroy
  has_many :pins, source: :status_pin, through: :statuses
  has_many :bookmarks, as: :entity, dependent: :destroy
  has_one :status_identity_verification, class_name: 'PageIdentityVerification'
  has_one :status_earn_money, class_name: 'EarnMoney', foreign_key: :entity_id
  has_one :page_blood_donation
  has_many :musics, foreign_key: 'page_owner_id'
  has_many :playlists, foreign_key: 'page_owner_id'
  has_many :report_violations, -> { where(entity_type: 'Page') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Page') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  has_and_belongs_to_many :page_categories, dependent: :destroy
  has_one :page_owner_account, -> { where(role: 'owner') }, class_name: 'PageAccount'
  has_one :owner, through: :page_owner_account, source: :account
  scope :publish, -> { where(is_published: true) }

  update_index('pages', :self)

  validates :website, format: { with: /\Ahttps?:\/\/[^\s]+?\.[^\s]+\z/, message: 'không hợp lệ' }, allow_blank: true
  # validates :description, presence: true

  after_create :add_owner_to_accounts
  after_create :sync_page_chat
  after_create :sync_marketplace
  after_create :push_gorse, if: :push_gorse?
  after_update :update_gorse
  after_create :send_message_to_kafka
  # before_save :set_field_geometry, if: :will_save_change_to_location?
  after_commit :update_suggestion, if: :saved_change_to_last_status_at?
  after_commit :sync_chat, if: :saved_change_to_avatar_or_title?, on: [:update]
  after_commit :sync_marketplace, if: :custom_condition?
  after_commit :delete_cache
  before_save :update_related_products_in_elasticsearch, if: :will_save_change_to_province_id?

  def update_related_products_in_elasticsearch
    UpdateProductWorker.perform_async(id) if page_purpose == 'sell_products'
  end

  def saved_change_to_avatar_or_title?
    saved_change_to_avatar_id? || saved_change_to_title? || saved_change_to_identity_verification? || saved_change_to_certified?
  end

  def custom_condition?
    changed_fields = %w(title description email username earn_money identity_verification certified phone_number province_id district_id ward_id address location page_type page_purpose like_count follow_count status shop_mall)
    changed_fields.any? { |field| saved_change_to_attribute?(field) }
  end

  def sync_marketplace
    if %w(sell_products sell_courses).include?(page_purpose)
      body = {
        "id": id.to_s,
        "title": title,
        "description": description,
        "email": email,
        "username": username,
        "page_accounts": page_accounts,
        "earn_money": earn_money,
        "identity_verification": identity_verification,
        "certified": certified,
        "phone_number": phone_number,
        "province_id": province_id,
        "district_id": district_id,
        "ward_id": ward_id,
        "address": address,
        "location": location,
        "page_type": page_type,
        "page_purpose": page_purpose,
        "account_id": account.id,
        "avatar_url": link_avatar_url,
        "like_count": like_count,
        "follow_count": follow_count,
        "status": status,
        "shop_mall": shop_mall,
        "request_at": request_at,
      }
      sync_api_marketplace(body, account, 'sync_page_marketplace')
    end
  end

  def sync_chat
    payload = {
      "teamId": id.to_s,
      "data": {
        "fname": title,
        "avatarUrl": link_avatar_url,
        "identity_verification": identity_verification,
        "certified": certified,
        "type": 1
      }
    }
    sync_api_chat(payload, account, 'update_team_chat')
  end

  def link_avatar_url
    if avatar_media.nil?
      avatarUrl = 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/images/default/missing.png'
    elsif avatar_media.show_url.nil?
      avatarUrl = full_asset_url(avatar_media.file.url(:small))
    else
      uri = URI(avatar_media.show_url)
      avatarUrl = 'https://' + uri.hostname + uri.path
    end
    avatarUrl
  end

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field].inspect
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end

  def follow?(account_id)
    page_follows.where(account_id: account_id).exists?
  end

  def add_owner_to_accounts
    page_accounts << PageAccount.new(account: account, role: :owner)
    page_invitations << PageInvitation.new(account: account, target_account: account, role: :owner, status: :approved)
    page_likes << PageLike.new(account: account)
    PageSetting.create(visitor_posts: :allow, age_restrictions: :public, page_id: id)
  end

  def sync_page_chat
    return unless account.present?
    
    payload = {
      "_id": id.to_s,
      "name": title,
      "fname": title,
      "avatarUrl": link_avatar_url,
      "members": [],
      "type": 1,
      "room": {
        "readOnly": false,
          "extraData": {
            "description": '',
              "broadcast": false,
              "encrypted": false,
          },
      },
      "entityType": 1,
      "identity_verification": identity_verification,
      "certified": certified,
    }
    # entityType: 0 là group, 1 là page
    sync_api_chat(payload, account, 'sync_team_chat')
  rescue => e
    Rails.logger.error("Failed to sync page chat for page #{id}: #{e.message}")
    # Don't re-raise to avoid blocking page creation
  end

  def update_suggestion
    # PageSuggestionService.new.call(self)
  end

  def page_access_age
    case page_setting&.age_restrictions
    when 'over17'
      17
    when 'over18'
      18
    when 'over21'
      21
    else
      0
    end
  end

  def delete_cache
    Rails.cache.delete("pages/#{id}")
  end

  def push_gorse
    EntityProducer.call({ account: account_id, entity_id: id, entity_type: 'page', action: 'create' })
  end

  def send_message_to_kafka
    PageManagementProducer.call({ pageId: id.to_s, pageName: title, pageType: page_type, managerId: owner.id.to_s, adminName: owner.display_name, phoneNumber: phone_number, monetizationEnabled: earn_money })
  end

  def push_gorse?
    banner_id.present? && avatar_id.present? && page_purpose == 'page_content' && status == 'active' && is_place == false && owner&.identity_verification
  end

  def update_gorse
    if previous_changes['banner_id'].present? || previous_changes['avatar_id'].present? || previous_changes['status'].present?
      action = banner_id.present? && avatar_id.present? && status == 'active' && is_place == false ? 'unhide' : 'hide'
      EntityProducer.call({ account: account_id, entity_id: id, entity_type: 'page', action: action })
    end
  end

  class << self
    def search_for(term, limit = 5, offset = 0, _options = {})
      stripped_term = term.strip

      query = Page.search_by_title(stripped_term)

      query.order(Arel.sql('length(title) ASC, title ASC'))
           .limit(limit)
           .offset(offset)
    end
  end

  private

  def attachment_linked_media_ids
    [avatar_attachment_id].compact
  end
end
