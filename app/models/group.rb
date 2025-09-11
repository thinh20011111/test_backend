# == Schema Information
#
# Table name: groups
#
#  id                            :bigint(8)        not null, primary key
#  account_id                    :bigint(8)
#  group_type_id                 :bigint(8)
#  title                         :string           not null
#  description                   :string
#  member_count                  :integer          default(0)
#  request_member_count          :integer          default(0)
#  slug                          :string
#  tags                          :string           default([]), is an Array
#  string                        :string           default([]), is an Array
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  is_private                    :boolean          default(FALSE)
#  is_visible                    :boolean          default(TRUE)
#  is_archived                   :boolean          default(FALSE)
#  cover_image_file_name         :string
#  cover_image_content_type      :string
#  cover_image_file_size         :bigint(8)
#  cover_image_updated_at        :datetime
#  requires_post_approval        :boolean          default(TRUE)
#  inactivate_reason             :integer
#  monitored_keywords            :string           default([]), is an Array
#  banner_id                     :bigint(8)
#  category_id                   :bigint(8)
#  last_status_at                :datetime         default(Tue, 09 Aug 2022 10:39:16.464803000 +07 +07:00)
#  statuses_count                :integer          default(0)
#  username                      :string
#  post_permission_setting       :string           default("NONE")
#  post_approval_setting         :string           default("NONE")
#  place_id                      :bigint(8)
#  earn_money                    :boolean          default(FALSE)
#  moments_count                 :bigint(8)        default(0)
#  group_status_alerts_count     :integer          default(0)
#  group_reported_statuses_count :integer          default(0)
#  approved_group_statuses_count :integer          default(0)
#  group_pending_statuses_count  :integer          default(0)
#  deleted_at                    :datetime
#  status                        :string           default("active")
#  count_report                  :integer          default(0)
#  report_violation_id           :bigint(8)
#  complain_id                   :bigint(8)
#
class Group < ApplicationRecord
  # == Schema Information
  #
  # Table name: groups
  #
  #  id                       :bigint(8)        not null, primary key
  #  account_id               :bigint(8)
  #  title                    :string           not null
  #  banner_post_id           :integer
  #  created_at               :datetime         not null
  #  updated_at               :datetime         not null
  #  member_count             :integer          default(0)
  #  request_member_count     :integer          default(0)
  #  slug                     :text
  #  group_type_id            :integer
  #  tags                     :string           default([]), is an Array
  #

  include PgSearch::Model
  include Paginable
  include Cacheable
  include GroupInteractions
  include GroupCoverImage
  include AccountSync
  include Discard::Model
  # pg_search_scope :whose_name_starts_with,against: :title, using { tsearch: { prefix: true }}
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  # ignoring: :accents
  self.discard_column = :deleted_at

  PER_ACCOUNT_LIMIT_PRO = 100
  PER_ACCOUNT_LIMIT_NORMAL = 10

  enum post_approval_setting: {
    'NONE': 'NONE',
    'ADMIN_ONLY': 'ADMIN_ONLY',
  }, _suffix: :post_approval_setting

  enum post_permission_setting: {
    'NONE': 'NONE',
    'ADMIN_ONLY': 'ADMIN_ONLY',
  }, _suffix: :post_permission_setting

  enum status: {
    'locked': 'locked', # by reported
    'active': 'active',
  }
  attr_accessor :score

  belongs_to :account, optional: true

  belongs_to :place, foreign_key: 'place_id', class_name: 'Page', optional: true

  belongs_to :banner_status, class_name: 'Status', foreign_key: 'banner_id', optional: true
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true
  has_one :banner, through: :banner_status
  has_one :distribution, as: :entity, dependent: :destroy

  has_many :group_accounts, inverse_of: :group, dependent: :destroy
  has_many :group_invitations, inverse_of: :group, dependent: :destroy
  has_many :accounts, through: :group_accounts

  has_many :group_join_requests, inverse_of: :group, dependent: :destroy
  has_many :join_requests, source: :account, through: :group_join_requests

  has_many :page_groups, dependent: :destroy
  has_many :pages, through: :page_groups

  # has_many :group_pinned_statuses, inverse_of: :group, dependent: :destroy
  # has_many :pinned_statuses, source: :status, through: :group_pinned_statuses

  has_many :group_status_alerts
  has_many :status_alerts, source: :status, through: :group_status_alerts

  has_many :group_removed_accounts, inverse_of: :group, dependent: :destroy
  has_many :removed_accounts, source: :account, through: :group_removed_accounts
  has_many :group_member_questions, inverse_of: :group, dependent: :destroy

  has_many :event_groups, inverse_of: :group, dependent: :destroy
  has_many :events, through: :event_groups
  has_many :group_rules
  has_many :albums
  has_many :statuses
  has_many :favourites, through: :statuses
  belongs_to :category, optional: true, foreign_key: 'category_id'
  has_many :earn_moneys, as: :entity, dependent: :destroy
  has_many :report_violations, -> { where(entity_type: 'Group') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Group') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  validates :title, presence: true

  USERNAME_RE = /[a-z0-9_]+([a-z0-9_\.-]+[a-z0-9_]+)?/i

  validates :username, uniqueness: true, allow_blank: true
  validates :username, format: { with: /\A#{USERNAME_RE}\z/i }, if: -> { will_save_change_to_username? }

  validates :description, presence: true, allow_blank: true

  validates_each :account_id, on: :create do |record, _attr, value|
    account = Account.find(value)
    # limit = account.is_pro ? PER_ACCOUNT_LIMIT_PRO : PER_ACCOUNT_LIMIT_NORMAL
    limit = PER_ACCOUNT_LIMIT_PRO

    record.errors.add(:base, 'You have reached the limit for group creation.') if Group.where(account_id: value).count >= limit
  end

  scope :active, -> { where(inactivate_reason: nil) }

  update_index('groups', :self)

  after_update :update_gorse
  before_save :set_slug
  after_create :push_gorse, if: :push_gorse?
  after_create :add_owner_to_accounts
  after_create :sync_group_chat
  after_commit :update_suggestion, if: :saved_change_to_last_status_at?
  after_commit :delete_cache
  after_create :send_message_to_kafka
  def member?(account_id)
    group_account.where(account_id: account_id).exists?
  end

  def send_message_to_kafka
    GroupManagementProducer.call({ groupId: id.to_s, groupName: title, groupType: is_private ? 'private' : 'public', categories: category.text, adminId: account_id.to_s, adminName: account.display_name, phoneNumber: account.user.phone_number, monetizationEnabled: earn_money })
  end

  def delete_cache
    Rails.cache.delete("groups/#{id}")
  end

  class << self
    def search_for(term, limit = 25, offset = 0, _options = {})
      Group.matching(:title, :contains, term)
           .includes(:category)
           .where(is_archived: false, is_visible: true)
           .order(member_count: :desc)
           .limit(limit)
           .offset(offset)
    end

    def search_for_members(group, term, limit)
      group_account = group.accounts.matching(:display_name, :contains, term[:q].strip).limit(limit)
      if term[:role]
        group_account.where(group_accounts: { role: term[:role] })
      else
        group_account
      end
    end

    def search_for_removed_accounts(group, term, limit)
      group.removed_accounts.matching(:username, :contains, term).limit(limit)
    end
  end

  def sync_group_chat
    # access_token = Doorkeeper::AccessToken.where(resource_owner_id: account.user.id, revoked_at: nil).first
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
      "entityType": 0,
    }
    # entityType: 0 là group, 1 là page
    # abort payload.inspect
    sync_api_chat(payload, account, 'sync_team_chat')
  end

  def destroy_team
    payload = {
      "teamId": id.to_s,
    }
    sync_api_chat(payload, account, 'delete_team_chat')
  end

  def push_gorse?
    !is_visible && banner_id.present? && inactivate_reason.nil? && status == 'active'
  end

  def push_gorse
    EntityProducer.call({ account: account_id, entity_id: id, entity_type: 'group', action: 'create' })
  end

  private

  def set_slug
    self.slug = if !slug.nil? && member_count > 50 && slug.nil?
                  slug.downcase.strip.gsub(' ', '-').gsub(/[^\w-]/, '')
                elsif !slug.nil? && member_count < 50 && slug.nil?
                  nil
                else
                  slug
                end
  end

  def update_suggestion
    # GroupSuggestionService.new.call(self)
  end

  def add_owner_to_accounts
    group_accounts << GroupAccount.new(account: account, role: :admin, write_permissions: true)
  end

  def update_gorse
    if previous_changes['banner_id'].present? || previous_changes['inactivate_reason'].present? || previous_changes['is_visible'].present? || previous_changes['status'].present?
      action = push_gorse? ? 'unhide' : 'hide'
      EntityProducer.call({ account: account_id, entity_id: id, entity_type: 'group', action: action })
    end
  end

  def link_avatar_url
    if banner.nil?
      avatarUrl = 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/images/default/missing.png'
    elsif banner.show_url.nil?
      avatarUrl = full_asset_url(banner.file.url(:small))
    else
      uri = URI(banner.show_url)
      avatarUrl = 'https://' + uri.hostname + uri.path
    end
    avatarUrl
  end
end
