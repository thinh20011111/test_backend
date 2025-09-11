# frozen_string_literal: true

class REST::TransactionSerializer < ActiveModel::Serializer
  attributes :id, :amount, :ecoin_amount, :status, :source_transaction, :account_balance, :note,
             :entity_type, :token, :created_at, :updated_at, :transaction_type

  belongs_to :account, serializer: REST::AccountSerializer
  belongs_to :target_account, serializer: REST::AccountSerializer
  belongs_to :project, if: :project_type?, serializer: REST::Project::ProjectSerializer
  belongs_to :course, if: :course_type?, serializer: REST::Course::CourseSerializer
  belongs_to :music, if: :music_type?, serializer: REST::Lightweight::MusicSerializer
  belongs_to :target_status, if: :status_type?, serializer: REST::Lightweight::StatusSerializer

  def id
    object.id.to_s
  end

  def account_balance
    instance_options[:account_balance]&.balance
  end

  def project_type?
    object.entity_type == 'Project'
  end

  def course_type?
    object.entity_type == 'Course'
  end

  def music_type?
    object.entity_type == 'Music'
  end

  def status_type?
    object.entity_type == 'Status'
  end

  def transaction_type
    if current_user.account_id == object.account_id && object.source_transaction != 'deposit'
      :expense
    else
      :income
    end
  end
end
