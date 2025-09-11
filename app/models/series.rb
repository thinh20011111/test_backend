# == Schema Information
#
# Table name: series
#
#  id                  :bigint(8)        not null, primary key
#  banner_file_name    :string
#  banner_content_type :string
#  banner_file_size    :bigint(8)
#  banner_updated_at   :datetime
#  avatar_file_name    :string
#  avatar_content_type :string
#  avatar_file_size    :bigint(8)
#  avatar_updated_at   :datetime
#  title               :string
#  description         :string
#  media_count         :integer          default(0)
#  visibility          :integer          default("draft"), not null
#  account_id          :bigint(8)        not null
#  page_id             :bigint(8)        not null
#  last_status_at      :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  followers_count     :bigint(8)        default(0)
#
class Series < ApplicationRecord
  include Paginable
  include SeriesAvatarImage
  include SeriesBannerImage
  include SeriesInteractions
  enum visibility: [:public, :friend, :private, :direct, :limited, :private_group, :pending, :rejected, :scheduled, :draft], _suffix: :visibility

  attr_readonly :page_id, :account_id
  belongs_to :account
  belongs_to :page, optional: true
  has_many :status_series
  has_many :series_follows
end
