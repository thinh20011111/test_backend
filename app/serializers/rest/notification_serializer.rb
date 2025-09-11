# frozen_string_literal: true

class REST::NotificationSerializer < ActiveModel::Serializer
  attributes :id, :activity_type, :type, :created_at, :read, :data_template
  attribute :order_id, if: :order_type?
  attribute :activity_id
  attribute :account, if: :response_reported_status_type?

  belongs_to :from_account, key: :account, unless: :response_reported_status_type?, serializer: REST::Lightweight::AccountSerializer

  belongs_to :target_status, key: :status, if: :status_type?, serializer: REST::Notification::StatusSerializer
  belongs_to :favourite, if: :favourite_type?, serializer: REST::Notification::FavouriteSerializer
  belongs_to :comment_favourite, if: :comment_favourite_type?, serializer: REST::Notification::CommentFavouriteSerializer
  belongs_to :target_comment, key: :comment, if: :comment_type?, serializer: REST::Notification::CommentSerializer
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :page_owner, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :request_change_title_page, if: :request_change_title_page?, serializer: REST::RequestChangeTitlePageSerializer
  belongs_to :target_group, key: :group, if: :group_type?, serializer: REST::Lightweight::GroupSerializer
  belongs_to :event, if: :event_type?, serializer: REST::Lightweight::EventSerializer
  belongs_to :recruit, if: :recruit_type?, serializer: REST::Recruit::RecruitSerializer
  belongs_to :family_member, if: :famility_member_type?, serializer: REST::FamilyMemberSerializer
  belongs_to :account_relationship, if: :account_relationship_type?, serializer: REST::AccountRelationshipSerializer
  belongs_to :project, if: :project_type?, serializer: REST::Lightweight::ProjectSerializer
  belongs_to :transfer, if: :transaction_type?, serializer: REST::TransactionSerializer
  belongs_to :music, if: :music_type?, serializer: REST::Lightweight::MusicSerializer
  belongs_to :playlist, if: :playlist_type?, serializer: REST::Music::PlaylistSerializer
  belongs_to :earn_money, if: :earn_money_type?, serializer: REST::EarnMoneySerializer
  belongs_to :page_identity_verification, if: :page_identity_verification_type?, serializer: REST::Notification::PageIdentityVerificationSerializer
  belongs_to :identity_verification, if: :identity_verification_type?, serializer: REST::Notification::IdentityVerificationSerializer
  belongs_to :account_request_certification, if: :account_request_certification_type?, serializer: REST::Notification::AccountRequestCertificationSerializer

  belongs_to :page_blood_donation, if: :page_blood_donation_type?, serializer: REST::Page::PageBloodDonationSerializer
  belongs_to :group_join_request, if: :group_join_request_type?, serializer: REST::RequestGroupSerializer
  belongs_to :complain_report, key: :complain, if: :complain_type?, serializer: REST::ComplainSerializer

  def id
    object.id.to_s
  end

  def activity_id
    object.activity_id.to_s
  end

  def order_id
    object.activity_id.to_s
  end

  def account
    {
      avatar_media: {
        id: nil,
        type: 'image',
        url: 'https://s3.hn-1.cloud.cmctelecom.vn/production/sn-web/default/emso.png',
        meta: nil,
        preview_url: 'https://s3.hn-1.cloud.cmctelecom.vn/production/sn-web/default/emso.png',
        remote_url: 'https://s3.hn-1.cloud.cmctelecom.vn/production/sn-web/default/emso.png',
        preview_remote_url: 'https://s3.hn-1.cloud.cmctelecom.vn/production/sn-web/default/emso.png',
        show_url: nil,
        status_id: nil,
        description: nil,
        position: nil,
        created_at: nil,
        frame: nil,
      },
      id: nil,
      username: nil,
      display_name: nil,
      avatar_static: 'https://s3.hn-1.cloud.cmctelecom.vn/production/sn-web/default/emso.png',
      gender: nil,
      earn_money: nil,
      certified: nil,
      identity_verification: nil,
      locked: nil,
      count_report: nil,
      relationships: nil,
    }
  end

  def page_blood_donation_type?
    object.type == :verification_blood_donation
  end

  def complain_type?
    [:approved_complain_report, :rejected_complain_report].include?(object.type)
  end

  def group_join_request_type?
    [:group_join_request].include?(object.type)
  end

  def request_change_title_page?
    [:rejected_change_title, :approved_change_title].include?(object.type)
  end

  def status_type?
    Notification::STATUS_TYPES.include?(object.type)
  end

  def favourite_type?
    [:favourite].include?(object.type)
  end

  def comment_favourite_type?
    [:comment_favourite].include?(object.type)
  end

  def comment_type?
    Notification::COMMENT_TYPES.include?(object.type)
  end

  def page_type?
    Notification::PAGE_TYPES.include?(object.type) || ([:approved_report_violation].include?(object.type) && object.activity_type == 'Page')
  end

  def group_type?
    Notification::GROUP_TYPES.include?(object.type) || ([:approved_report_violation].include?(object.type) && object.activity_type == 'Group')
  end

  def event_type?
    Notification::EVENT_TYPES.include?(object.type) || ([:approved_report_violation].include?(object.type) && object.activity_type == 'Event')
  end

  def recruit_type?
    Notification::RECRUIT_TYPES.include?(object.type) || ([:approved_report_violation].include?(object.type) && object.activity_type == 'Recruit')
  end

  def famility_member_type?
    [:family_member, :approved_family_member, :rejected_family_member].include?(object.type)
  end

  def account_relationship_type?
    [:account_relationship].include?(object.type)
  end

  def project_type?
    Notification::PROJECT_TYPES.include?(object.type) || ([:approved_report_violation].include?(object.type) && object.activity_type == 'Project')
  end

  def transaction_type?
    Notification::TRANSACTION_TYPES.include?(object.type)
  end

  def music_type?
    Notification::MUSIC_TYPES.include?(object.type) || ([:approved_report_violation, :approved_complain_report].include?(object.type) && object.activity_type == 'Music')
  end

  def playlist_type?
    Notification::PLAYLIST_TYPES.include?(object.type)
  end

  def earn_money_type?
    Notification::EARN_MONEY_TYPES.include?(object.type)
  end

  def page_identity_verification_type?
    [:approved_page_identity_verification, :rejected_page_identity_verification].include?(object.type)
  end

  def identity_verification_type?
    [:approved_identity_verification, :rejected_identity_verification].include?(object.type)
  end

  def order_type?
    Notification::ORDER_TYPES.include?(object.type)
  end

  def account_request_certification_type?
    [:response_account_request].include?(object.type)
  end

  def response_reported_status_type?
    [:response_reported_status].include?(object.type)
  end
end
