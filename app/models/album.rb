# == Schema Information
#
# Table name: albums
#
#  id             :bigint(8)        not null, primary key
#  account_id     :bigint(8)        not null
#  title          :string           not null
#  category       :integer
#  media_count    :integer
#  description    :string
#  visibility     :integer          default("public"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  page_id        :bigint(8)
#  group_id       :bigint(8)
#  statuses_count :integer
#
class Album < ApplicationRecord
  include Paginable
  include AttachmentLinkedConcern
  attr_readonly :group_id, :page_id, :account_id, :category
  enum visibility: [:public, :friend, :private, :direct, :limited], _suffix: :visibility
  enum category: [:avatar, :banner], _suffix: :category
  validates :title, length: { maximum: 15, message: 'Không vượt quá 15 ký tự' }
  belongs_to :account
  belongs_to :page, optional: true
  belongs_to :group, optional: true
  has_one :media_attachment
  has_many :media_attachments
end
