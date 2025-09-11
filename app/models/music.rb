# == Schema Information
#
# Table name: musics
#
#  id                  :bigint(8)        not null, primary key
#  name                :string           not null
#  lyrics              :text
#  media_id            :bigint(8)        not null
#  music_category_id   :bigint(8)
#  status_id           :bigint(8)
#  account_id          :bigint(8)        not null
#  page_owner_id       :bigint(8)        not null
#  views_count         :bigint(8)        default(0)
#  status              :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  banner_id           :bigint(8)
#  note                :text
#  from_account_id     :bigint(8)
#  account_approve_id  :bigint(8)
#  description         :text
#  approval_time       :datetime
#  copyright_id        :bigint(8)
#  complain_id         :bigint(8)
#  report_violation_id :bigint(8)
#
class Music < ApplicationRecord
  include PgSearch::Model
  include Paginable
  include Cacheable
  include MusicInteractions
  include AttachmentLinkedConcern

  update_index('musics', :self)
  enum status: {
    pending: 'pending',
    rejected: 'rejected',
    approved: 'approved',
    locked: 'locked'
  }

  belongs_to :account
  belongs_to :page_owner, class_name: 'Page', foreign_key: 'page_owner_id'
  belongs_to :music_category, optional: true
  belongs_to :media, class_name: 'MediaAttachment'
  belongs_to :banner, class_name: 'MediaAttachment', optional: true
  belongs_to :copyright, class_name: 'MediaAttachment', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  belongs_to :report_violation, optional: true
  belongs_to :complain, class_name: 'ComplainReport', optional: true
  has_many :music_invitation_authors, dependent: :destroy
  has_many :music_authors, dependent: :destroy
  has_many :accounts, through: :music_authors
  has_many :music_histories, dependent: :destroy
  has_many :songlist_musics, dependent: :destroy
  has_many :playlist_musics, dependent: :destroy
  has_many :playlists, through: :playlist_musics
  has_many :report_violations, -> { where(entity_type: 'Music') }, foreign_key: 'entity_id', dependent: :destroy
  has_many :complains, -> { where(entity_type: 'Music') }, class_name: 'ComplainReport', foreign_key: 'entity_id', dependent: :destroy
  pg_search_scope :search_by_name, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }
  validates :description, length: { maximum: 5000, message: "không vượt quá 5000 ký tự" }

  cache_associated :banner,
                   :playlists,
                   :media,
                   :copyright,
                   accounts: [:avatar_media],
                   account: [:avatar_media],
                   account_approve: [avatar_media: [status_media: [:status_stat]], banner: [status_media: [:status_stat]]],
                   page_owner: [:page_categories, :banner, :avatar_media]

  private

  def attachment_linked_media_ids
    [media_id, banner_id].compact
  end
end
