# == Schema Information
#
# Table name: recruits
#
#  id                   :bigint(8)        not null, primary key
#  account_id           :bigint(8)        not null
#  page_id              :bigint(8)
#  title                :string           not null
#  recruit_category_id  :bigint(8)        not null
#  job_description      :text             not null
#  company_description  :text             not null
#  requirement          :text             not null
#  benefits             :text             not null
#  work_experience      :text
#  working_form         :integer
#  level                :integer
#  recruitments_count   :integer
#  gender               :integer
#  salary_min           :float
#  salary_max           :float
#  due_date             :datetime
#  followers_count      :integer          default(0)
#  candidates_count     :integer          default(0)
#  visibility           :integer          default("public"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  page_owner_id        :bigint(8)
#  banner_id            :bigint(8)
#  address              :text
#  recruit_applys_count :integer          default(0)
#  province_id          :bigint(8)
#  district_id          :bigint(8)
#  ward_id              :bigint(8)
#  status               :string           default("active")
#  report_violation_id  :bigint(8)
#  complain_id          :bigint(8)
#  location             :jsonb
#
class Recruit < ApplicationRecord
  include Paginable
  include PgSearch::Model
  include RecruitInteractions
  include Cacheable
  include AttachmentLinkedConcern

  pg_search_scope :search_by_title, against: :title, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  after_commit :update_suggestion, if: :saved_change_to_due_date_or_status?

  def update_suggestion
    if (due_date.nil? || (due_date && due_date > Time.current)) && status == 'suggestion' && visibility.to_sym == :public
      timeline_key = 'suggestion:recruit'
      $redis.zadd(timeline_key, Time.now.to_i, id)
    end
  end

  belongs_to :recruit_category, optional: true
  belongs_to :account
  belongs_to :page, optional: true
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true
  belongs_to :banner, class_name: 'MediaAttachment', foreign_key: 'banner_id', optional: true
  has_many :recruit_followers, dependent: :destroy
  has_many :recruit_invitations, dependent: :destroy
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true
  belongs_to :province, optional: true
  belongs_to :district, optional: true
  belongs_to :ward, optional: true
  has_many :report_violations, -> { where(entity_type: 'Recruit') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Recruit') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  enum status: { pending: 'pending', rejected: 'rejected', active: 'active', locked: 'locked', suggestion: 'suggestion' }
  enum visibility: [:public, :friend, :private], _suffix: :visibility
  enum gender: [:all, :men, :women], _suffix: :gender
  enum working_form: [:fulltime, :parttime, :remote, :internship], _suffix: :working_form
  enum level: [:staff, :leader, :manager, :internship], _suffix: :level
  enum work_experience: {
    less_than_one: 'Dưới 1 năm kinh nghiệm',
    one: '1 năm kinh nghiệm',
    two: '2 năm kinh nghiệm',
    three: '3 năm kinh nghiệm',
    four: '4 năm kinh nghiệm',
    five: '5 năm kinh nghiệm',
    more_than_five: 'Trên 5 năm kinh nghiệm',
  }
  has_many :recruit_applies, dependent: :destroy

  # before_save :set_field_geometry, if: :will_save_change_to_location?

  # def set_field_geometry
  #   field_points = [:location]
  #   field_points.each do |field|
  #     self[field] = if !self[field].nil? && self[field].is_a?(Hash) && self[field][:lat] && self[field][:lng]
  #                     RGeo::Geographic.spherical_factory(srid: 4326).point(self[field][:lng], self[field][:lat])
  #                   end
  #   end
  # end

  cache_associated :recruit_category,
                   :banner,
                   page: [:avatar_status, :avatar_media],
                   page_owner: [:avatar_status, :avatar_media],
                   account: [:avatar_media, :avatar_status]

  private

  def attachment_linked_media_ids
    [banner_id].compact
  end

  def saved_change_to_due_date_or_status?
    saved_change_to_due_date? || saved_change_to_status?
  end
end
