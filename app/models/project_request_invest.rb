# == Schema Information
#
# Table name: project_request_invests
#
#  id                 :bigint(8)        not null, primary key
#  name               :string
#  company            :string
#  address            :string
#  email              :string
#  phone_number       :string
#  amount             :bigint(8)
#  share              :bigint(8)
#  status             :string
#  account_id         :bigint(8)        not null
#  project_id         :bigint(8)        not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_approve_id :bigint(8)
#
class ProjectRequestInvest < ApplicationRecord
    include Paginable
    include Cacheable
    include PgSearch::Model
    enum status: {
        pending: 'pending',
        rejected: 'rejected',
        approved: 'approved',
    }
    belongs_to :account
    belongs_to :project
    belongs_to :account_approve, class_name: 'Account', foreign_key: 'account_approve_id', optional: true

    pg_search_scope :search_by_title, against: :name, ignoring: :accents, using: {
        tsearch: { prefix: true },
    }
end
