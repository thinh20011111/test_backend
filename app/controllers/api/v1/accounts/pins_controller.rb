# frozen_string_literal: true

class Api::V1::Accounts::PinsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }
  before_action :require_user!
  before_action :set_account

  def index
    scope = Status.where(account_id: params[:account_id], target_account_id: params[:account_id])
                  .includes(:status_pin)
                  .where.not(status_pin: { id: nil })
                  .reorder('status_pin.created_at desc')
    scope = if current_account.id == @account.id
              scope
            elsif current_account.friends?(@account.id)
              scope.where(visibility: [:public, :friend])
            else
              scope.where(visibility: :public)
            end
    @statuses = cache_collection scope, Status
    render json: @statuses, each_serializer: REST::StatusSerializer, pinned: true,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           account_relationships: AccountRelationshipsPresenter.new(@statuses.pluck(:account_id), current_user&.account_id)
  end

  def create
    AccountPin.create!(account: current_account, target_account: @account)
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships_presenter
  end

  def destroy
    pin = AccountPin.find_by(account: current_account, target_account: @account)
    pin&.destroy!
    render json: @account, serializer: REST::RelationshipSerializer, relationships: relationships_presenter
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def relationships_presenter
    AccountRelationshipsPresenter.new([@account.id], current_user.account_id)
  end
end
