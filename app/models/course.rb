# == Schema Information
#
# Table name: courses
#
#  id                    :bigint(8)        not null, primary key
#  account_id            :bigint(8)
#  title                 :string           not null
#  course_category_id    :bigint(8)        not null
#  price                 :float            not null
#  free                  :boolean          not null
#  target_audience       :string
#  description_course    :string
#  description_company   :string
#  benefits              :string
#  followers_count       :integer          default(0)
#  participants_count    :integer          default(0)
#  rating                :float            default(0.0)
#  status                :string
#  note                  :string
#  visibility            :integer          default("public"), not null
#  address               :string
#  refund_policy         :string
#  phone_number          :string
#  page_owner_id         :bigint(8)
#  banner_id             :bigint(8)
#  introduction_video_id :bigint(8)
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  allow_discussion      :boolean          default(TRUE)
#  age_restrictions      :integer          default("all")
#  rating_count          :integer          default(0)
#  rating_sum            :integer          default(0)
#  moderator_id          :bigint(8)
#  shares_count          :bigint(8)        default(0)
#  video_counts          :integer          default(0)
#  from_account_id       :bigint(8)
#  location              :jsonb
#
class Course < ApplicationRecord
  include Paginable
  include PgSearch::Model
  include CourseInteractions
  include Cacheable
  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  validates :price, numericality: { greater_than_or_equal_to: 0 }
  belongs_to :account
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true
  belongs_to :from_account, class_name: 'Account', foreign_key: 'from_account_id', optional: true
  belongs_to :course_category, optional: true
  has_many :course_hosts, dependent: :destroy
  has_many :course_followers, dependent: :destroy
  has_many :course_invitations, dependent: :destroy
  has_many :course_invitation_hosts, dependent: :destroy
  has_many :statuses, dependent: :destroy
  has_many :course_chapters, dependent: :destroy
  has_many :course_participants
  has_many :course_faqs, dependent: :destroy
  NUMBER_REGEX = /\d[0-9]\)*\z/
  validates :phone_number, format: { with: NUMBER_REGEX, allow_blank: true }, length: { maximum: 15, minimum: 10 }, if: -> { will_save_change_to_phone_number? }
  enum visibility: [:public, :friend, :private], _suffix: :visibility
  enum age_restrictions: [:all, :kid, :adult], _suffix: :age_restrictions
  enum status: {
    draft: 'draft',
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
  }
  belongs_to :banner, class_name: 'MediaAttachment', foreign_key: 'banner_id', optional: true
  belongs_to :introduction_video, class_name: 'MediaAttachment', foreign_key: 'introduction_video_id', optional: true
  has_many :transactions, as: :entity
  belongs_to :moderator, class_name: 'Account', foreign_key: 'moderator_id', optional: true

  # before_save :set_field_geometry, if: :will_save_change_to_location?

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end

  cache_associated :banner,
                   :page_owner,
                   account: [:avatar_media, :avatar_status]
end
