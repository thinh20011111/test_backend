# frozen_string_literal: true
# == Schema Information
#
# Table name: customer_cares
#
#  id         :bigint(8)        not null, primary key
#  describe   :text
#  page_id    :bigint(8)        not null
#  account_id :bigint(8)        not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

class CustomerCare < ApplicationRecord
  include Cacheable
  include Paginable

  belongs_to :page
  belongs_to :account
  validates :describe, presence: true
end
