# == Schema Information
#
# Table name: projects
#
#  id                             :bigint(8)        not null, primary key
#  account_id                     :bigint(8)
#  title                          :string           not null
#  description_project            :string           not null
#  description_company            :string           not null
#  category_id                    :bigint(8)        not null
#  banner_id                      :bigint(8)
#  plan                           :string           not null
#  target_value                   :float            not null
#  real_value                     :float            default(0.0)
#  start_date                     :datetime         not null
#  due_date                       :datetime         not null
#  followers_count                :integer          default(0)
#  backers_count                  :integer          default(0)
#  status                         :text
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  page_owner_id                  :bigint(8)
#  visibility                     :integer          default("public")
#  page_id                        :bigint(8)
#  address                        :text
#  risks                          :text
#  refund_policy                  :text
#  note                           :text
#  phone_number                   :string
#  introduction_video_id          :bigint(8)
#  identity_card_front_id         :bigint(8)
#  identity_card_back_id          :bigint(8)
#  business_license_id            :bigint(8)
#  identity_verification_video_id :bigint(8)
#  commitment_form_id             :bigint(8)
#  pitchdeck_id                   :bigint(8)
#  moderator_id                   :bigint(8)
#  donate_value                   :float            default(0.0)
#  statuses_count                 :bigint(8)        default(0)
#  shares_count                   :bigint(8)        default(0)
#  from_account_id                :bigint(8)
#  project_donates_count          :integer          default(0)
#  approval_time                  :datetime
#  account_approve_id             :bigint(8)
#  complain_id                    :bigint(8)
#  report_violation_id            :bigint(8)
#  location                       :jsonb
#
class Project < ApplicationRecord
  after_create :association_page
  include ProjectInteractions
  include UserRoles
  include AttachmentLinkedConcern
  after_commit :update_suggestion, if: :saved_change_to_start_date_or_status?

  def update_suggestion
    if (due_date && due_date > Time.current) && status.to_sym == :approved && visibility.to_sym == :public
      timeline_key = 'suggestion:project'
      $redis.zadd(timeline_key, Time.now.to_i, id)
    end
  end

  NUMBER_REGEX = /\d[0-9]\)*\z/

  belongs_to :category, optional: true
  belongs_to :banner_status, class_name: 'Status', foreign_key: 'banner_id', optional: true
  has_one :banner, through: :banner_status
  belongs_to :category, optional: true
  belongs_to :account
  belongs_to :page, optional: true
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  has_many :project_invitations, dependent: :destroy
  has_many :project_follower, dependent: :destroy
  has_many :faqs, dependent: :destroy
  has_many :statuses
  has_many :project_hosts, dependent: :destroy
  has_many :project_invitation_hosts, dependent: :destroy
  belongs_to :introduction_video, class_name: 'MediaAttachment', foreign_key: 'introduction_video_id', optional: true
  belongs_to :identity_card_front, class_name: 'MediaAttachment', foreign_key: 'identity_card_front_id', optional: true
  belongs_to :identity_card_back, class_name: 'MediaAttachment', foreign_key: 'identity_card_back_id', optional: true
  belongs_to :business_license, class_name: 'MediaAttachment', foreign_key: 'business_license_id', optional: true
  belongs_to :identity_verification_video, class_name: 'MediaAttachment', foreign_key: 'identity_verification_video_id', optional: true
  belongs_to :commitment_form, class_name: 'MediaAttachment', foreign_key: 'commitment_form_id', optional: true
  belongs_to :pitchdeck, class_name: 'MediaAttachment', foreign_key: 'pitchdeck_id', optional: true
  belongs_to :moderator, class_name: 'Account', foreign_key: 'moderator_id', optional: true
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true
  has_many :report_violations, -> { where(entity_type: 'Project') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Project') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  validates :phone_number, format: { with: NUMBER_REGEX, allow_blank: true }, length: { maximum: 15, minimum: 10 }, if: -> { will_save_change_to_phone_number? }
  validates :introduction_video, presence: true
  # validates :identity_card_front_id, presence: true
  # validates :identity_card_back_id, presence: true
  # validates :business_license_id, presence: true
  # validates :identity_verification_video_id, presence: true
  validates :commitment_form_id, presence: true

  include Paginable
  include PgSearch::Model
  include Cacheable
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  enum visibility: [:public, :friend, :private], _suffix: :visibility

  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
    locked: 'locked',
  }

  has_many :project_pages, dependent: :destroy
  has_many :pages, through: :project_pages

  has_many :project_groups, dependent: :destroy
  has_many :groups, through: :project_groups

  has_many :groups
  has_many :pages
  has_many :transactions, as: :entity
  has_many :backers

  # before_save :set_field_geometry, if: :will_save_change_to_location?

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end

  def association_page
    if page_id
      ProjectPage.create(page_id: page_id, project_id: id)
    end
    RemovalProjectDistributionWorker.perform_at(due_date, id)
  end

  cache_associated  :category,
                    :introduction_video,
                    :identity_card_front,
                    :identity_card_back,
                    :business_license,
                    :identity_verification_video,
                    :commitment_form,
                    :pitchdeck,
                    :moderator,
                    :banner_status,
                    banner: [status_media: [:status_stat]],
                    page: [:page_categories, :avatar_status, :avatar_media],
                    page_owner: [:page_categories, :avatar_status, :avatar_media],
                    account: [:avatar_media, :avatar_status]

  private

  def attachment_linked_media_ids
    [introduction_video_id, identity_card_front_id, identity_card_back_id, business_license_id, identity_verification_video_id, commitment_form_id, pitchdeck_id].compact
  end

  def saved_change_to_start_date_or_status?
    saved_change_to_start_date? || saved_change_to_status?
  end
end
