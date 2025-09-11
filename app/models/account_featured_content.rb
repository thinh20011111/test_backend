# == Schema Information
#
# Table name: account_featured_contents
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  title       :string           not null
#  media_count :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  banner_id   :bigint(8)
#
class AccountFeaturedContent < ApplicationRecord
  include Paginable
  belongs_to :account
  belongs_to :banner, class_name: 'MediaAttachment', foreign_key: :banner_id
  has_many :featured_attachments
  has_one :featured_attachment

  has_many :media_attachments, through: :featured_attachments, source: :media_attachment
  has_one :media_attachment, through: :featured_attachment, source: :media_attachment
end
