# frozen_string_literal: true
# == Schema Information
#
# Table name: notifications
#
#  id              :bigint(8)        not null, primary key
#  activity_id     :bigint(8)        not null
#  activity_type   :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :bigint(8)        not null
#  from_account_id :bigint(8)        not null
#  type            :string
#  read            :boolean          default(FALSE)
#  source_id       :bigint(8)
#  source_type     :string
#  page_owner_id   :bigint(8)
#  data_template   :jsonb
#

class Notification < ApplicationRecord
  self.inheritance_column = nil
  validates :account_id, uniqueness: { scope: [:activity_type, :activity_id, :from_account_id, :type] }
  include Paginable

  LEGACY_TYPE_CLASS_MAP = {
    'Mention' => :mention,
    'StatusTag' => :status_tag,
    'CommentTag' => :comment_tag,
    'Comment' => :comment,
    'Status'        => :reblog,
    'Follow'        => :follow,
    'FollowRequest' => :follow_request,
    'Favourite'     => :favourite,
    'CommentFavourite' => :comment_favourite,
    'Poll' => :poll,
    'FriendshipRequest' => :friendship_request,
    'GroupInvitation' => :group_invitation,
    'Group' => :group_invitation_host,
    'ApprovedGroupStatus' => :approved_group_status,
    'RejectedGroupStatus' => :rejected_group_status,
    'GroupPendingStatus' => :group_pending_status,
    'GroupStatusAlert' => :group_status_alert,
    'GroupStatusPosted' => :group_status_posted,
    'PageStatusAlert' => :page_status_alert,
    'GroupReportedStatus' => :group_reported_status,
    'ResponseReportedStatus' => :report,
    'ResponseAccountRequest' => :response_account_request,
    'PageInvitation' => :page_invitation,
    'PageInvitationFollow' => :page_invitation_follow,
    'PageFollow' => :page_follow,
    'EventInvitation' => :event_invitation,
    'EventInvitationHost' => :event_invitation_host,
    'MusicInvitationAuthor' => :event_invitation_author,
    'ProductInvitation' => :product_invitation,
    'RecruitInvitation' => :recruit_invitation,
    'CourseInvitation' => :course_invitation,
    'CourseInvitationHost' => :course_invitation_host,
    'Course' => :course,
    'Project' => :project,
    'ProjectInvitation' => :project_invitation,
    'ProjectInvitationHost' => :project_invitation_host,
    'Backer' => :project_donate,
    'RecruitApply' => :recruit_apply,
    # 'RecruitFollower' => :recruit_follower,
    'IdentityVerification' => :identity_verification,
    'PageIdentityVerification' => :page_identity_verification,
    'FamilyMember' => :family_member,
    'AccountRelationship' => :account_relationship,
    'RequestChangeTitlePage' => :request_change_title_page,
    'ReportViolation' => :report_violation,
    'PageBloodDonation' => :page_blood_donation,
    'Brand' => :brand,
    'Feedback' => :feedback,
    'RefundRequest' => :refund_request,
    'ComplainReport' => :complain_report,
  }.freeze

  TIME_SPAM = 1

  TYPES = %i(
    mention
    status_tag
    comment_tag
    created_status
    bad_status
    deleted_status
    bad_comment
    status
    reblog
    follow
    follow_request
    favourite
    comment_favourite
    poll
    group_invitation
    accept_group_invitation
    group_invitation_host
    accept_group_invitation_host
    moderator_group_invitation_host
    accept_moderator_group_invitation_host
    approved_group_status
    rejected_group_status
    group_pending_status
    group_status_alert
    page_status_alert
    group_reported_status
    response_reported_status
    response_account_request
    friendship_request
    accept_friendship_request
    page_invitation
    admin_page_invitation
    moderator_page_invitation
    accept_admin_page_invitation
    accept_moderator_page_invitation
    page_invitation_follow
    accept_page_invitation_follow
    page_follow
    accept_page_follow
    event_invitation
    accept_event_invitation
    accept_follow_event_invitation
    event_invitation_host
    accept_event_invitation_host
    music_invitation_author
    accept_music_invitation_author
    approved_music
    rejected_music
    approved_playlist
    rejected_playlist
    comment
    group_join_request
    approved_group_join_request
    product_invitation
    accept_product_invitation
    recruit_invitation
    accept_recruit_invitation
    course_invitation
    accept_course_invitation
    course_invitation_host
    accept_course_invitation_host
    rejected_course
    approved_course
    recruit_apply
    accept_recruit_apply
    recruit_follower
    approved_identity_verification
    rejected_identity_verification
    approved_earn_money
    rejected_earn_money
    approved_page_identity_verification
    rejected_page_identity_verification
    family_member
    approved_family_member
    rejected_family_member
    account_relationship
    project_invitation
    accept_project_invitation
    project_invitation_host
    accept_project_invitation_host
    project_donate
    approved_project
    rejected_project
    destroy_project
    status_donate
    music_donate
    donate
    new_order
    cancel_order
    update_order_status
    history_finance
    approved_merchant_payment_request
    receive_auto_payment
    new_rating
    remove_product_rating
    new_shop_balance
    new_pending_balance
    shop_pending_balance
    new_campaign
    new_complain
    approved_complain
    rejected_complain
    course
    event
    project
    notification_template
    update_delivery_address
    approved_change_title
    rejected_change_title
    approved_report_violation
    approved_report_course
    approved_custom_brand
    rejected_custom_brand
    rejected_feed_back_bad_status
    approved_feed_back_bad_status
    approved_feedback
    friend_birthday
    status_refund_request
    new_comment_refund_request
    request_return_product
    accepted_refund
    emso_rejected_refund
    emso_approved_refund
    verification_blood_donation
    approved_complain_report
    rejected_complain_report
    approved_complain_report_marketplace
    rejected_complain_report_marketplace
    product_status
    group_status_posted
  ).freeze

  STATUS_TYPES = %i(
    reblog
    status
    mention
    poll
    status_tag
    created_status
    bad_status
    deleted_status
    group_pending_status
    group_status_alert
    group_status_posted
    page_status_alert
    group_reported_status
    status_donate
    event
    project
  ).freeze

  COMMENT_TYPES = %i(
    comment_tag
    comment
    bad_comment
  ).freeze

  PAGE_TYPES = %i(
    page_invitation
    admin_page_invitation
    moderator_page_invitation
    accept_admin_page_invitation
    accept_moderator_page_invitation
    page_invitation_follow
    accept_page_invitation_follow
    page_follow
    accept_page_follow
    page_status_alert
  ).freeze

  GROUP_TYPES = %i(
    group_invitation
    accept_group_invitation
    group_invitation_host
    accept_group_invitation_host
    moderator_group_invitation_host
    accept_moderator_group_invitation_host
    approved_group_status
    rejected_group_status
    group_pending_status
    group_status_alert
    approved_group_join_request
    group_status_posted
  ).freeze

  EVENT_TYPES = %i(
    event_invitation
    accept_event_invitation
    accept_follow_event_invitation
    event_invitation_host
    accept_event_invitation_host
  ).freeze

  MUSIC_TYPES = %i(
    music_invitation_author
    accept_music_invitation_author
    music_donate
    approved_music
    rejected_music
  ).freeze

  PLAYLIST_TYPES = %i(
    approved_playlist
    rejected_playlist
  ).freeze

  PRODUCT_TYPES = %w(
    product_invitation
    accept_product_invitation
    product_status
  ).freeze

  PROJECT_TYPES = %i(
    project_invitation
    accept_project_invitation
    project_invitation_host
    accept_project_invitation_host
    project_donate
    approved_project
    rejected_project
    destroy_project
  ).freeze

  COURSE_TYPES = %w(
    course_invitation
    accept_course_invitation
    course_invitation_host
    accept_course_invitation_host
    rejected_course
    approved_course
    approved_report_course
  ).freeze

  TRANSACTION_TYPES = %i(
    donate
  ).freeze

  EARN_MONEY_TYPES = %i(
    approved_earn_money
    rejected_earn_money
  ).freeze

  RECRUIT_TYPES = %i(
    recruit_invitation
    accept_recruit_invitation
    recruit_apply
    accept_recruit_apply
    recruit_follower
  ).freeze

  ORDER_TYPES = %w(
    new_order
    cancel_order
    update_order_status
    history_finance
    new_rating
    remove_product_rating
    new_shop_balance
    new_pending_balance
    shop_pending_balance
  ).freeze

  PAYMENT_TYPES = %w(
    approved_merchant_payment_request
    receive_auto_payment
  ).freeze

  REFUND_REQUEST_TYPES = %w(
    status_refund_request
    new_comment_refund_request
    request_return_product
    accepted_refund
    emso_rejected_refund
    emso_approved_refund
  ).freeze

  CAMPAIGN_TYPES = %w(
    new_campaign
  ).freeze

  COMPLAIN_TYPES = %w(
    new_complain
    approved_complain
    rejected_complain
  ).freeze

  COMPLAIN_REPORT_TYPES = %i(
    approved_complain_report
    rejected_complain_report
  ).freeze

  COMPLAIN_REPORT_MK_TYPES = %w(
    approved_complain_report_marketplace
    rejected_complain_report_marketplace
  )

  REPORT_VIOLATION_TYPES = %i(
    approved_report_violation
  ).freeze

  BRAND_TYPES = %w(
    approved_custom_brand
    rejected_custom_brand
  ).freeze

  FAMILY_MEMBER_TYPES = %i(
    family_member
    approved_family_member
    rejected_family_member
  ).freeze

  ACCOUNT_RELATIONSHIP_TYPES = %i(
    account_relationship
  ).freeze

  TARGET_STATUS_INCLUDES_BY_TYPE = {
    mention: :mention,
    poll: :poll,
    status_tag: :status_tag,
    group_reported_status: :group_reported_status,
    status_donate: :status_donate,
    page_invitation: :page_invitation,
    admin_page_invitation: :page_invitation,
    moderator_page_invitation: :page_invitation,
    accept_admin_page_invitation: :page_invitation,
    accept_moderator_page_invitation: :page_invitation,
    page_follow: :page_follow,
    page_invitation_follow: :page_invitation_follow,
    accept_page_invitation_follow: :page_invitation_follow,

    group_invitation: :group_invitation,
    accept_group_invitation: :group_invitation,
    group_invitation_host: :group_invitation,
    accept_group_invitation_host: :group_invitation,
    moderator_group_invitation_host: :group_invitation,
    accept_moderator_group_invitation_host: :group_invitation,
    approved_group_join_request: :group_join_request,
    group_join_request: :group_join_request,

    event_invitation: :event_invitation,
    accept_event_invitation: :event_invitation,
    accept_follow_event_invitation: :event_invitation,
    event_invitation_host: :event_invitation_host,
    accept_event_invitation_host: :event_invitation_host,

    music_invitation_author: :music_invitation_author,
    accept_music_invitation_author: :music_invitation_author,
    music_donate: :transfer,

    project_invitation: :project_invitation,
    accept_project_invitation: :project_invitation,
    project_invitation_host: :project_invitation_host,
    accept_project_invitation_host: :project_invitation_host,
    project_donate: :transfer,

    recruit_invitation: :recruit_invitation,
    accept_recruit_invitation: :recruit_invitation,
    recruit_apply: :recruit_apply,
    accept_recruit_apply: :recruit_apply,
    # recruit_follower: :recruit_follower,
    complain_report: :complain_report,
  }.freeze

  belongs_to :account, optional: true
  belongs_to :from_account, class_name: 'Account', optional: true
  belongs_to :activity, polymorphic: true, optional: true

  belongs_to :mention, foreign_key: 'activity_id', optional: true
  belongs_to :status_tag, foreign_key: 'activity_id', optional: true
  belongs_to :comment_tag, foreign_key: 'activity_id', optional: true
  belongs_to :comment, foreign_key: 'activity_id', optional: true
  belongs_to :status,         foreign_key: 'activity_id', optional: true
  belongs_to :reblog,         foreign_key: 'activity_id', optional: true
  belongs_to :follow,         foreign_key: 'activity_id', optional: true
  belongs_to :follow_request, foreign_key: 'activity_id', optional: true
  belongs_to :favourite,      foreign_key: 'activity_id', optional: true
  belongs_to :comment_favourite, foreign_key: 'activity_id', optional: true
  belongs_to :poll, foreign_key: 'activity_id', optional: true
  belongs_to :group_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :page, foreign_key: 'activity_id', optional: true
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id', optional: true
  belongs_to :request_change_title_page, foreign_key: 'activity_id', optional: true
  belongs_to :group_invitation_host, foreign_key: 'activity_id', optional: true
  belongs_to :group, foreign_key: 'activity_id', optional: true
  belongs_to :page_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :page_invitation_follow, foreign_key: 'activity_id', optional: true
  belongs_to :page_follow, foreign_key: 'activity_id', optional: true
  belongs_to :friendship_request, foreign_key: 'activity_id', optional: true
  belongs_to :event_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :event_invitation_host, foreign_key: 'activity_id', optional: true
  belongs_to :music_invitation_author, foreign_key: 'activity_id', optional: true
  belongs_to :music, foreign_key: 'activity_id', optional: true
  belongs_to :playlist, foreign_key: 'activity_id', optional: true
  belongs_to :group_join_request, foreign_key: 'activity_id', optional: true
  belongs_to :product_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :recruit_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :course_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :course_invitation_host, foreign_key: 'activity_id', optional: true
  belongs_to :course, foreign_key: 'activity_id', optional: true
  belongs_to :project, foreign_key: 'activity_id', optional: true
  belongs_to :project_invitation, foreign_key: 'activity_id', optional: true
  belongs_to :project_invitation_host, foreign_key: 'activity_id', optional: true
  belongs_to :transfer, class_name: 'Transaction', foreign_key: 'activity_id', optional: true
  belongs_to :recruit_apply, foreign_key: 'activity_id', optional: true
  # belongs_to :recruit_follower, foreign_key: 'activity_id', optional: true
  belongs_to :identity_verification, foreign_key: 'activity_id', optional: true
  belongs_to :page_identity_verification, foreign_key: 'activity_id', optional: true
  belongs_to :group_join_request, foreign_key: 'activity_id', optional: true

  belongs_to :earn_money, foreign_key: 'activity_id', optional: true

  belongs_to :family_member, foreign_key: 'activity_id', optional: true
  belongs_to :account_relationship, foreign_key: 'activity_id', optional: true

  belongs_to :group_reported_status, foreign_key: 'activity_id', optional: true
  belongs_to :report, foreign_key: 'activity_id', optional: true
  belongs_to :page_blood_donation, foreign_key: 'activity_id', optional: true
  belongs_to :account_request_certification, foreign_key: 'activity_id', optional: true
  belongs_to :report_violation, foreign_key: 'activity_id', optional: true
  belongs_to :complain_report, class_name: 'ComplainReport', foreign_key: 'activity_id', optional: true

  validates :type, inclusion: { in: TYPES }

  scope :without_suspended, -> { joins(:from_account).merge(Account.without_suspended) }

  scope :browserable, ->(exclude_types = [], account_id = nil) {
    types = TYPES - exclude_types.map(&:to_sym)

    if account_id.nil?
      where(type: types)
    else
      where(type: types, from_account_id: account_id)
    end
  }

  def type
    @type ||= (super || LEGACY_TYPE_CLASS_MAP[activity_type]).to_sym
  end

  def target_status
    case type
    when :status, :created_status, :bad_status, :deleted_status
      status
    when :reblog
      status
    when :mention
      mention&.status
    when :status_tag
      status_tag&.status
    when :poll
      poll&.status
    when :group_pending_status, :group_status_alert, :page_status_alert, :group_status_posted
      status
    when :group_reported_status
      group_reported_status.status
    when :status_donate
      transfer.target_status
    when :favourite
      favourite&.status
    when :event, :project
      status
    end
  end

  def target_comment
    case type
    when :comment, :bad_comment
      comment
    when :comment_tag
      comment_tag&.comment
    end
  end

  def page
    case type
    when :approved_report_violation, :approved_complain_report
      activity
    when :page_invitation, :accept_admin_page_invitation, :accept_moderator_page_invitation, :admin_page_invitation, :moderator_page_invitation
      page_invitation&.page
    when :page_follow
      page_follow&.page
    when :page_invitation_follow, :accept_page_invitation_follow
      page_invitation_follow&.page
    when :page_status_alert
      activity&.page
    end
  end

  def target_group
    case type
    when :group_invitation, :accept_group_invitation, :group_invitation_host, :accept_group_invitation_host, :moderator_group_invitation_host, :accept_moderator_group_invitation_host
      group_invitation&.group
    when :approved_group_join_request, :group_join_request
      group_join_request&.group
    when :approved_group_status, :rejected_group_status, :approved_report_violation, :approved_complain_report
      group
    when :group_status_alert, :group_status_posted
      status&.group
    end
  end

  def event
    case type
    when :event_invitation, :accept_event_invitation, :accept_follow_event_invitation
      event_invitation&.event
    when :event_invitation_host, :accept_event_invitation_host
      event_invitation_host&.event
    when :approved_report_violation, :approved_complain_report
      activity
    end
  end

  def music
    case type
    when :music_invitation_author, :accept_music_invitation_author
      music_invitation_author&.music
    when :music_donate
      transfer.music
    when :approved_music, :rejected_music, :approved_report_violation, :approved_complain_report
      activity
    end
  end

  def playlist
    case type
    when :approved_playlist, :rejected_playlist, :approved_report_violation, :approved_complain_report
      activity
    end
  end

  def product
    case type
    when :product_invitation, :accept_product_invitation
      product_invitation&.product
    end
  end

  def project
    case type
    when :project_invitation, :accept_project_invitation
      project_invitation&.project
    when :project_invitation_host, :accept_project_invitation_host
      project_invitation_host&.project
    when :project_donate
      transfer&.project
    when :rejected_project, :approved_project, :destroy_project, :approved_report_violation, :approved_complain_report
      activity
    end
  end

  def course
    case type
    when :course_invitation, :accept_course_invitation
      course_invitation&.course
    when :course_invitation_host, :accept_course_invitation_host
      course_invitation_host&.course
    when :rejected_course
      activity
    when :approved_course
      activity
    end
  end

  def recruit
    case type
    when :recruit_invitation, :accept_recruit_invitation
      recruit_invitation&.recruit
    when :recruit_apply, :accept_recruit_apply
      recruit_apply&.recruit
    when :accept_product_invitation, :approved_report_violation, :approved_complain_report
      entity
    end
  end

  def order
    case type
    when :new_order, :cancel_order, :update_order_status, :history_finance, :new_shop_balance, :new_pending_balance, :shop_pending_balance
      activity
    when :new_rating, :remove_product_rating
      activity.order
    end
  end

  def campaign
    case type
    when :new_campaign
      activity
    end
  end

  def complain
    case type
    when :new_complain, :approved_complain, :rejected_complain
      activity
    end
  end

  class << self
    def preload_cache_collection_target_statuses(notifications, &_block)
      notifications.group_by(&:type).each do |type, grouped_notifications|
        next if (%w(notification_template update_delivery_address) + Notification::COURSE_TYPES + Notification::ORDER_TYPES + Notification::PRODUCT_TYPES + Notification::CAMPAIGN_TYPES + Notification::COMPLAIN_TYPES).include?(type.to_s)
        associations = TARGET_STATUS_INCLUDES_BY_TYPE[type]
        next unless associations

        # Instead of using the usual `includes`, manually preload each type.
        # If polymorphic associations are loaded with the usual `includes`, other types of associations will be loaded more.
        ActiveRecord::Associations::Preloader.new(
          records: grouped_notifications,
          associations: associations
        ).call
      end

      unique_target_statuses = notifications.map(&:target_status).compact.uniq
      # Call cache_collection in block
      cached_statuses_by_id = yield(unique_target_statuses).index_by(&:id)

      notifications.each do |notification|
        next if notification.target_status.nil?

        cached_status = cached_statuses_by_id[notification.target_status.id]

        case notification.type
        when :status, :created_status, :bad_status, :deleted_status
          notification.status = cached_status
        when :comment, :group_status_alert, :page_status_alert, :group_status_posted
          notification.status = cached_status
        when :reblog
          notification.status = cached_status
        when :favourite
          notification.favourite.status = cached_status
        when :mention
          notification.mention.status = cached_status
        when :status_tag
          notification.status_tag.status = cached_status
        when :poll
          notification.poll.status = cached_status
        end
      end

      notifications
    end

    def preload_cache_collection(notifications, entity_type, types, options_associations = [])
      notifications.group_by(&:type).each do |type, grouped_notifications|
        next unless types.include?(type)
        if TARGET_STATUS_INCLUDES_BY_TYPE[type]
          if type == :event_invitation_host
            # abort [activity: options_associations].inspect
          end
          associations = [TARGET_STATUS_INCLUDES_BY_TYPE[type] => options_associations] if TARGET_STATUS_INCLUDES_BY_TYPE[type]
        else
          associations = options_associations
        end
        next unless associations
        # Instead of using the usual `includes`, manually preload each type.
        # If polymorphic associations are loaded with the usual `includes`, other types of associations will be loaded more.

        ActiveRecord::Associations::Preloader.new(
          records: grouped_notifications,
          associations: associations
        ).call
      end

      unique_target_entity = notifications.map(&entity_type).compact.uniq
      # Call cache_collection in block
      cached_entity_by_id = yield(unique_target_entity).index_by(&:id)

      notifications.each do |notification|
        next if notification[entity_type].nil?
        cached_page = cached_entity_by_id[notification[entity_type].id]
        notification[entity_type] = cached_page
      end

      notifications
    end
  end

  after_initialize :set_from_account
  after_initialize :set_source
  before_validation :set_from_account
  before_validation :set_source
  after_destroy :cancel_notification

  private

  def set_from_account
    return unless new_record?
    case activity_type
    when 'Status', 'Follow', 'Favourite', 'FollowRequest', 'Poll', 'FriendshipRequest', 'GroupInvitation', 'GroupInvitationHost', 'PageInvitation',
      'PageInvitationFollow', 'PageFollow', 'EventInvitation', 'EventInvitationHost', 'GroupJoinRequest', 'Group',
      'ProjectInvitation', 'ProjectInvitationHost', 'RecruitInvitation', 'RecruitApply', 'MusicInvitationAuthor', 'RecruitFollower',
       'Transaction', 'GroupReportedStatus', 'Project', 'Report', 'RequestChangeTitlePage', 'ReportViolation', 'Music', 'Playlist', 'ComplainReport', 'PageBloodDonation', 'CommentTag', 'CommentFavourite', 'Comment'

      self.from_account_id = if type.start_with?('accept')
                               activity&.target_account_id
                             elsif %w(approved_project rejected_project approved_change_title
                                      rejected_change_title response_reported_status
                                      approved_music rejected_music approved_playlist rejected_playlist
                                      rejected_complain_report approved_complain_report verification_blood_donation).include?(type.to_s)
                               activity.account_approve_id
                             elsif %w(approved_report_course poll).include?(type.to_s)
                               return
                             else
                               activity&.account_id
                             end

    when 'StatusTag', 'Mention', 'GroupStatusAlert', 'PageStatusAlert'
      self.from_account_id = activity&.status&.account_id
    when 'IdentityVerification', 'PageIdentityVerification', 'EarnMoney', 'Project', 'Feedback'
      self.from_account_id = activity&.from_account_id
    when 'FamilyMember'
      self.from_account_id = if type.to_s == 'family_member'
                               activity&.partner_id
                             else
                               activity&.account_id
                             end
    when 'AccountRelationship'
      self.from_account_id = activity&.account_id
    when 'Account'
      self.from_account_id = type.to_s == 'friend_birthday' ? activity_id : account_id
    end
  end

  def set_source
    return unless new_record?
    case type
    when :comment
      self.source_id = activity.status.id
      self.source_type = Status.name
    when :comment_favourite
      self.source_id = activity.comment_id
      self.source_type = Comment.name
    when :reblog
      self.source_id = activity.reblog_of_id
      self.source_type = Status.name
    when :favourite, :status_tag, :mention
      self.source_id = activity.status_id
      self.source_type = Status.name
    when :group_status_alert, :group_reported_status, :group_invitation, :group_invitation_host, :group_status_posted
      self.source_id = activity.group_id
      self.source_type = Group.name
    when :approved_group_status, :group_pending_status, :rejected_group_status
      self.source_id = activity.id
      self.source_type = Group.name
    when :page_status_alert, :page_invitation, :page_invitation_follow, :page_follow, :page_identity_verification
      self.source_id = activity.page_id
      self.source_type = Page.name
    when :event_invitation, :event_invitation_host
      self.source_id = activity.event_id
      self.source_type = Event.name
    when :recruit_invitation, :recruit_apply
      self.source_id = activity.recruit_id
      self.source_type = Recruit.name
    when :course_invitation_host, :course_invitation
      self.source_id = activity_id
      self.source_type = 'Course'
    when :project_invitation, :project_invitation_host
      self.source_id = activity.project_id
      self.source_type = Project.name
      # when :approved_complain_report, :rejected_complain_report
      #   self.source_id = activity.id
      #   self.source_type = activity_type
    end
  end

  def cancel_notification
    ::Web::CancelEmsoNotificationWorker.perform_async(id)
  end
end
