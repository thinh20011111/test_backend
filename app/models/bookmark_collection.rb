# == Schema Information
#
# Table name: bookmark_collections
#
#  id         :bigint(8)        not null, primary key
#  account_id :bigint(8)
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class BookmarkCollection < ApplicationRecord
  include Paginable
  include Cacheable
  validates :name, uniqueness: { scope: :account_id }, presence: true
  has_many :bookmarks, dependent: :destroy
end
