# == Schema Information
#
# Table name: transactions
#
#  id                    :bigint(8)        not null, primary key
#  account_id            :bigint(8)
#  target_account_id     :bigint(8)
#  note                  :string
#  source_transaction    :integer
#  source_transaction_id :string
#  amount                :bigint(8)
#  token                 :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  entity_id             :bigint(8)
#  entity_type           :string
#  order_id              :bigint(8)
#  status                :string           default("pending")
#  transaction_number    :bigint(8)
#  page_id               :bigint(8)
#  ecoin_amount          :bigint(8)
#  transaction_type      :string
#
class Transaction < ApplicationRecord
  include Paginable
  include Cacheable
  self.ignored_columns = ['detail_type']
  belongs_to :account, inverse_of: :statuses
  belongs_to :target_account, class_name: 'Account', foreign_key: 'target_account_id', optional: true
  validates :token, uniqueness: true, allow_nil: true
  validates :order_id, uniqueness: true, allow_nil: true
  enum source_transaction: [
    :transfer, #0
    :donate, #1
    :withdraw, #2
    :deposit, #3
    :payment, #4
    :payment_voucher, #5
    :donate_project, #6
    :invest_project, #7
    :payment_course, #8
    :payment_order, #9
    :donate_post, #10
    :donate_comment, #11
    :donate_page, #12
    :donate_music #13
  ]
  enum entity_type: {
    Project: 'Project',
    Course: 'Course',
    Music: 'Music',
    Status: 'Status',
  }

  # enum detail_type: {
  #   donate_project: 'donate_project',
  #   invest_project: 'invest_project',
  #   payment_course: 'payment_course',
  #   payment_order: 'payment_order',
  # }

  enum status: {
    pending: 'pending',
    success: 'success',
    error: 'error',
  }

  enum transaction_type: {
    income: 'income',
    expense: 'expense',
  }

  belongs_to :page, optional: true
  belongs_to :entity, polymorphic: true, optional: true
  belongs_to :project, foreign_key: 'entity_id', optional: true
  belongs_to :course, foreign_key: 'entity_id', optional: true
  belongs_to :music, foreign_key: 'entity_id', optional: true
  belongs_to :target_status, foreign_key: 'entity_id', class_name: 'Status', optional: true

  after_create :increment_real_value, if: :real_value?

  def increment_real_value
    amount = 0
    if attributes['source_transaction'] == 'invest_project'
      amount = attributes['amount']
      entity&.increment!(:real_value, amount)
    elsif attributes['source_transaction'] == 'donate_project'
      amount = attributes['ecoin_amount']
      entity&.increment!(:donate_value, amount)
    end
    @backer = Backer.where(account_id: attributes['account_id'], project_id: attributes['entity_id'], detail_type: attributes['source_transaction']).first_or_create!

    @backer.update!(donate_value: (@backer.donate_value + amount))
  
  end

  def real_value?
    attributes['entity_id'].present? && (attributes['source_transaction'] == 'donate_project' || attributes['source_transaction'] == 'invest_project')
  end

  after_create :create_participant, if: :participant_change?

  def create_participant
    @participant = CourseParticipant.where(account_id: attributes['account_id'], course_id: attributes['entity_id'], price: attributes['amount']).first_or_create!
  end

  def participant_change?
    attributes['entity_id'].present? && (attributes['detail_type'] == 'payment_course')
  end
end
