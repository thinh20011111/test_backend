# == Schema Information
#
# Table name: feedbacks
#
#  id                   :bigint(8)        not null, primary key
#  account_id           :bigint(8)        not null
#  feedback_category_id :bigint(8)        not null
#  description          :text
#  note                 :text
#  feedback_type        :string
#  status               :string
#  from_account_id      :bigint(8)
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  entity_id            :bigint(8)
#
class Feedback < ApplicationRecord
    include Paginable
    belongs_to :account
    belongs_to :from_account, class_name: 'Account',  optional: true
    belongs_to :feedback_category, optional: true
    has_many :feedback_files
    has_many :media_attachments, through: :feedback_files
    enum status: {
        pending: 'pending',
        rejected: 'rejected',
        approved: 'approved',
    },  _suffix: :status

    enum feedback_type: {
        error: 'error',
        contribution: 'contribution',
    }, _suffix: :feedback_type
    validates :feedback_type, :presence => true
end
