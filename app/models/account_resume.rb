# == Schema Information
#
# Table name: account_resumes
#
#  id                  :bigint(8)        not null, primary key
#  account_id          :bigint(8)        not null
#  title               :string
#  template            :text
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_information :jsonb
#
class AccountResume < ApplicationRecord
  include Paginable
  validates :title, presence: true, uniqueness: { scope: :account_id }
  belongs_to :account
end
