# == Schema Information
#
# Table name: playlists
#
#  id                 :bigint(8)        not null, primary key
#  name               :string           not null
#  code               :string
#  banner_id          :bigint(8)
#  description        :text
#  account_id         :bigint(8)        not null
#  page_owner_id      :bigint(8)
#  views_count        :bigint(8)        default(0)
#  musics_count       :bigint(8)        default(0)
#  music_category_id  :bigint(8)
#  status             :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  note               :text
#  from_account_id    :bigint(8)
#  created_by_admin   :boolean          default(FALSE)
#  account_approve_id :bigint(8)
#
class Playlist < ApplicationRecord
  include AttachmentLinkedConcern
  include Cacheable
  include PgSearch::Model
  enum status: {
    pending: 'pending',
      rejected: 'rejected',
      approved: 'approved',
  }
  update_index('playlists', :self)
  validates :name, presence: true, length: { minimum: 3, maximum: 200 }, format: { without: /\A[^[:punct:]]\z/ }
  validates :description, length: { maximum: 5000, message: "không vượt quá 5000 ký tự" }
  belongs_to :account
  belongs_to :banner, class_name: 'MediaAttachment'
  belongs_to :page_owner, class_name: 'Page', optional: true
  belongs_to :music_category
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true
  has_many :playlist_categories
  has_many :playlist_musics, dependent: :destroy
  has_many :playlist_histories, dependent: :destroy
  has_many :musics, through: :playlist_musics

  pg_search_scope :search_by_name, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  private

  def attachment_linked_media_ids
    [banner_id].compact
  end
end
