# frozen_string_literal: true

class Api::V1::AccountRelationshipsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!

  def create
    @account_relationship = current_account.account_relationship
    if params[:partner_id].nil?
      @account_relationship = AccountRelationship.create!(relationship_params.merge(account: current_account, status: 'approved'))
    else
      @account_relationship = AccountRelationship.create!(relationship_params.merge(account: current_account, status: 'pending'))
      # LocalNotificationWorker.perform_async(@account_relationship.partner_id, @account_relationship.id, @account_relationship.class.name, :account_relationship)
      LocalNotificationProducer.call({ receiver_account_id: @account_relationship.partner_id, activity_id: @account_relationship.id, activity_class_name: @account_relationship.class.name, type: :account_relationship })
    end
    render json: @account_relationship, serializer: REST::AccountRelationshipSerializer
  end

  def update
    @account_relationship = AccountRelationship.find_by!(id: params[:id])
    if params[:relationship_category_id].nil?
      @account_relationship.destroy unless @account_relationship.nil?
    elsif params[:partner_id].nil?
      @account_relationship.update(relationship_params.merge(status: 'approved'))
    else
      @account_relationship.update(relationship_params.merge(status: 'pending'))
      LocalNotificationWorker.perform_async(@account_relationship.partner_id, @account_relationship.id, @account_relationship.class.name, :account_relationship)
      LocalNotificationProducer.call({ receiver_account_id: @account_relationship.partner_id, activity_id: @account_relationship.id, activity_class_name: @account_relationship.class.name, type: :account_relationship })
    end
    render json: @account_relationship, serializer: REST::AccountRelationshipSerializer
  end

  def response_request
    @account_relationship = AccountRelationship.find_by!(id: params[:id])
    @account_relationship.update(status: params[:status])
    Notification.where(activity: @account_relationship, type: :account_relationship).delete_all
    render json: @account_relationship, serializer: REST::AccountRelationshipSerializer
  end

  def destroy
    @relationship = AccountRelationship.find_by!(id: params[:id], account: current_account)
    @relationship.destroy!
    render_empty_success
  end

  private

  def relationship_params
    params.permit(
      :relationship_category_id,
      :partner_id,
      :visibility,
      :start_date
    )
  end
end
