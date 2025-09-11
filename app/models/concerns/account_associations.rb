# frozen_string_literal: true

module AccountAssociations
  extend ActiveSupport::Concern

  included do
    # Local users
    has_one :user, inverse_of: :account, dependent: :destroy

    # E2EE
    has_many :devices, dependent: :destroy, inverse_of: :account

    # Timelines
    has_many :statuses, inverse_of: :account, dependent: :destroy
    has_many :favourites, inverse_of: :account, dependent: :destroy
    has_many :bookmarks, inverse_of: :account, dependent: :destroy
    has_many :mentions, inverse_of: :account, dependent: :destroy
    has_many :notifications, inverse_of: :account, dependent: :destroy
    has_many :conversations, class_name: 'AccountConversation', dependent: :destroy, inverse_of: :account
    has_many :scheduled_statuses, inverse_of: :account, dependent: :destroy

    # Pinned statuses
    has_many :status_pins, inverse_of: :account, dependent: :destroy
    has_many :pinned_statuses, -> { reorder('status_pins.created_at DESC') }, through: :status_pins, class_name: 'Status', source: :status

    # bookmarked statuses
    has_many :status_bookmarks, inverse_of: :account, dependent: :destroy, class_name: 'Bookmark'
    has_many :bookmarked_statuses, -> { reorder('bookmarks.created_at DESC') }, through: :status_bookmarks, class_name: 'Status', source: :status

    # Endorsements
    has_many :account_pins, inverse_of: :account, dependent: :destroy
    has_many :endorsed_accounts, through: :account_pins, class_name: 'Account', source: :target_account

    # Media
    has_many :media_attachments, dependent: :destroy
    has_many :polls, dependent: :destroy
    has_many :poll_votes, dependent: :destroy

    # Report relationships
    has_many :reports, dependent: :destroy, inverse_of: :account
    has_many :targeted_reports, class_name: 'Report', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account

    has_many :report_notes, dependent: :destroy
    has_many :custom_filters, inverse_of: :account, dependent: :destroy

    # Moderation notes
    has_many :account_moderation_notes, dependent: :destroy, inverse_of: :account
    has_many :targeted_moderation_notes, class_name: 'AccountModerationNote', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account
    has_many :account_warnings, dependent: :destroy, inverse_of: :account
    has_many :targeted_account_warnings, class_name: 'AccountWarning', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account

    # Albums (that the account is on, not owned by the account)
    has_many :albums, inverse_of: :account, dependent: :destroy, class_name: 'Album'

    # Lists (that the account is on, not owned by the account)
    has_many :list_accounts, inverse_of: :account, dependent: :destroy
    has_many :lists, through: :list_accounts

    # Lists (owned by the account)
    has_many :owned_lists, class_name: 'List', dependent: :destroy, inverse_of: :account

    # Page invitation follow
    has_many :page_invitation_follows, class_name: 'PageInvitationFollow', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account

    # Page invitation
    has_many :page_invitations, class_name: 'PageInvitation', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account

    # Group invitation
    has_many :group_invitations, class_name: 'GroupInvitation', foreign_key: :target_account_id, dependent: :destroy, inverse_of: :target_account

    # Group join request
    has_many :group_join_requests

    # Event invitation
    has_many :event_invitations, class_name: 'EventInvitation'
    has_many :invited_events, class_name: 'EventInvitation', foreign_key: :target_account_id

    # Account migrations
    belongs_to :moved_to_account, class_name: 'Account', optional: true
    has_many :migrations, class_name: 'AccountMigration', dependent: :destroy, inverse_of: :account
    has_many :aliases, class_name: 'AccountAlias', dependent: :destroy, inverse_of: :account

    # Hashtags
    has_and_belongs_to_many :tags
    has_many :featured_tags, -> { includes(:tag) }, dependent: :destroy, inverse_of: :account

    # Account deletion requests
    has_one :deletion_request, class_name: 'AccountDeletionRequest', inverse_of: :account, dependent: :destroy

    # Follow recommendations
    has_one :follow_recommendation_suppression, inverse_of: :account, dependent: :destroy

    # Account statuses cleanup policy
    has_one :statuses_cleanup_policy, class_name: 'AccountStatusesCleanupPolicy', inverse_of: :account, dependent: :destroy

    has_one :general_information, class_name: 'AccountGeneralInformation'
    has_one :account_relationship
    has_many :family_members, -> { order(id: :desc) }

    belongs_to :banner_status, class_name: 'Status', foreign_key: :banner_id, optional: true
    has_one :banner, through: :banner_status
    belongs_to :avatar_status, class_name: 'Status', foreign_key: :avatar_id, optional: true
    has_one :avatar_media, through: :avatar_status

    # group
    has_many :group_accounts
    has_many :groups, through: :group_accounts
    has_many :group_removed_accounts
    # page
    has_many :pages
    has_many :friendship_requests

    has_many :page_likes

    has_many :page_follows

    has_many :page_blocks, class_name: 'PageBlock', foreign_key: :target_account_id

    # event
    has_many :event_accounts
    has_many :events, through: :event_accounts

    # hobbies
    has_many :account_categories
    has_many :hobbies, source: :category, through: :account_categories

    # blocks
    has_many :block_pages
    has_many :block_messages
    has_many :block_invitation_events

    # Settings
    has_one :account_setting

    # Search histories
    has_many :search_histories
    has_many :watch_histories

    has_many :account_featured_contents
    has_many :allow_notification_posts
    has_one :account_general_information
    has_many :projects

    has_one :distribution, as: :entity, dependent: :destroy
    # Group join request
    has_many :music_invitation_authors, foreign_key: :target_account_id
    has_many :playlists
    has_many :songlists

    has_one :status_identity_verification, class_name: 'IdentityVerification', foreign_key: :account_id
    has_one :status_earn_money, class_name: 'EarnMoney', foreign_key: :entity_id

    # block
    has_many :blocks, dependent: :destroy
    has_many :blocked, class_name: 'Block', foreign_key: :target_account_id

    # report
    belongs_to :report_violation, optional: true
    belongs_to :complain, class_name: 'ComplainReport', optional: true

    has_many :comments
    has_many :comment_attachments
    has_many :comment_favourites
  end
end
