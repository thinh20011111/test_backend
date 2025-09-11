# == Schema Information
#
# Table name: search_histories
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  keyword     :string           not null
#  entity_id   :bigint(8)
#  entity_type :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  search_type :string
#
class SearchHistory < ApplicationRecord
  include Paginable
  include Cacheable
  belongs_to :account
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :target_account, class_name: 'Account', foreign_key: 'entity_id', optional: true
  belongs_to :page, foreign_key: 'entity_id', optional: true
  belongs_to :group, foreign_key: 'entity_id', optional: true
  belongs_to :music, foreign_key: 'entity_id', optional: true
end
