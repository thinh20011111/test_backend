# == Schema Information
#
# Table name: songlists
#
#  id         :bigint(8)        not null, primary key
#  name       :string           not null
#  account_id :bigint(8)        not null
#  banner_id  :bigint(8)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Songlist < ApplicationRecord
  include Cacheable
  include Paginable
  include AttachmentLinkedConcern
  has_many :songlist_musics, dependent: :destroy
  belongs_to :account
  belongs_to :banner,  class_name: 'MediaAttachment', optional: true

  private

  def attachment_linked_media_ids
    [banner_id].compact
  end
end
