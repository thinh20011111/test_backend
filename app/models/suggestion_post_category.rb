# == Schema Information
#
# Table name: suggestion_post_categories
#
#  id               :bigint(8)        not null, primary key
#  account_id       :bigint(8)        not null
#  post_category_id :bigint(8)        not null
#  views_count      :integer          default(1), not null
#  source_type      :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class SuggestionPostCategory < ApplicationRecord
    belongs_to :account
    belongs_to :post_category
end
