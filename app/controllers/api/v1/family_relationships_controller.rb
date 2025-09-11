# frozen_string_literal: true

class Api::V1::FamilyRelationshipsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!
  before_action :set_relationship, only: [:show, :update, :destroy, :response_request]

  def create
    @family_relationship = FamilyMember.create!(relationship_params.merge(account: current_account, status: 'pending'))
    @category = FamilyRelationshipCategory.find(relationship_params[:family_relationship_category_id])

    @reverse_category = FamilyRelationshipCategory.where(code: @category['reverse_relationship']).first

    @family_member = FamilyMember.create!(family_relationship_category_id: @reverse_category[:id], account_id: relationship_params[:partner_id],
                                          partner_id: current_account[:id], visibility: relationship_params[:visibility], status: 'pending')

    # LocalNotificationWorker.perform_async(@family_member.account_id, @family_member.id, @family_member.class.name, :family_member)
    LocalNotificationProducer.call({ receiver_account_id: @family_member.account_id, activity_id: @family_member.id, activity_class_name: @family_member.class.name, type: :family_member })
    render json: @family_relationship, serializer: REST::FamilyMemberSerializer
  end

  def update
    @family_member.update(relationship_params)
    @category = FamilyRelationshipCategory.find(relationship_params[:family_relationship_category_id])
    @reverse_category = FamilyRelationshipCategory.where(code: @category['reverse_relationship']).first
    @family_member_reverser.update(family_relationship_category_id:  @reverse_category[:id],
                                   visibility: relationship_params[:visibility], account_id: relationship_params[:partner_id])

    render json: @family_member, serializer: REST::FamilyMemberSerializer
  end

  def response_request
    @family_member.update(status: params[:status])
    @family_member_reverser.update(status: params[:status])
    notification_type = params[:status] == 'approved' ? 'approved_family_member' : 'rejected_family_member'
    # LocalNotificationWorker.new.perform(@family_member.partner_id, @family_member.id, @family_member.class.name, notification_type)
    LocalNotificationProducer.call({ receiver_account_id: @family_member.partner_id, activity_id: @family_member.id, activity_class_name: @family_member.class.name, type: notification_type })
    Notification.where(activity: @family_member, type: :family_member).delete_all
    render json: @family_member, serializer: REST::FamilyMemberSerializer
  end

  def destroy
    @family_member.destroy!
    @family_member_reverser&.destroy!
    render_empty_success
  end

  private

  def relationship_params
    params.permit(
      :family_relationship_category_id,
      :partner_id,
      :visibility
    )
  end

  def set_relationship
    @family_member = FamilyMember.find(params[:id])
    @category = FamilyRelationshipCategory.find(@family_member[:family_relationship_category_id])
    @reverse_category = FamilyRelationshipCategory.where(code: @category['reverse_relationship']).first
    @family_member_reverser = FamilyMember.where(family_relationship_category_id: @reverse_category[:id],
                                                 account_id: @family_member[:partner_id], partner_id: @family_member[:account_id]).first
  end
end
