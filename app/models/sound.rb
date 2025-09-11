# frozen_string_literal: true
# == Schema Information
#
# Table name: sounds
#
#  id                 :bigint(8)        not null, primary key
#  name               :string
#  account_id         :bigint(8)        not null
#  media_id           :bigint(8)        not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  author             :string
#  banner_id          :bigint(8)
#  account_approve_id :bigint(8)
#  status             :string           default("pending")
#

class Sound < ApplicationRecord
  include Cacheable
  include Paginable
  include PgSearch::Model
  belongs_to :account
  belongs_to :media, class_name: 'MediaAttachment', foreign_key: 'media_id', optional: true
  belongs_to :banner, class_name: 'MediaAttachment', foreign_key: 'banner_id', optional: true
  belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true

  pg_search_scope :search_by_name, against: :name, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  pg_search_scope :search_by_author, against: :author, ignoring: :accents, using: {
    tsearch: { prefix: true },
  }

  validates :name, presence: true

  enum status: {
    pending: 'pending',
    approved: 'approved',
    rejected: 'rejected'
  }
end
