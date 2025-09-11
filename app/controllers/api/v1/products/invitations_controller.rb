# frozen_string_literal: true

class Api::V1::Products::InvitationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]

  before_action :require_user!
  before_action :set_product
  before_action :set_target_account, only: [:create]

  def create
    @target_accounts.each do |target_account|
      raise ActiveRecord::RecordNotFound if invitation_not_possible?(target_account)
      raise Mastodon::ValidationError, "#{target_account} Không phải bạn bè của bạn" unless current_account.friends?(target_account)
      raise Mastodon::ValidationError, "Tài khoản #{target_account} đã bị khóa" if target_account.locked?
      @invitation = ProductInvitation.where(product: @product, account: current_account, status: :pending, target_account: target_account).first_or_initialize
      unless @invitation.persisted?
        @invitation.save
        NotifyService.new.call(@invitation.target_account, :product_invitation, @invitation)
      end
    end
    render_empty_success
  end

  def invitations_respond
    ApplicationRecord.transaction do
      if params[:status] == 'rejected'
        ProductInvitation.where(product: @product, target_account: current_account, status: :pending).update(status: params[:type])
        render json: { message: 'ok', type: params[:type] }
      elsif params[:status] == 'approved'
        @product_invitation = ProductInvitation.find_by!(product_id: @product[:id], target_account: current_account)
        @product_follower = ProductFollower.where(product_id: @product[:id], account_id: current_account.id).first_or_create
        unless @product_follower.persisted?
          @product_follower.save
        end
        @product_invitation.update(status: 'approved')
        # LocalNotificationWorker.perform_async(@product_invitation.account_id, @product_invitation.id, @product_invitation.class.name, :accept_product_invitation)
        LocalNotificationProducer.call({ receiver_account_id: @product_invitation.account_id, activity_id: @product_invitation.id, activity_class_name: @product_invitation.class.name, type: :accept_product_invitation })
        render_empty_success
      else
        render json: { message: 'error', error: true }, status: 422
      end
    end
  end

  private

  def set_product
    @product = Product.find(params[:product_id])
  end

  def set_target_account
    @target_accounts = Account.find(product_inviation_params[:target_account_ids])
  end

  def invitation_not_possible?(target_account)
    target_account.nil? || target_account.id == current_account.id || target_account.suspended?
  end

  def product_inviation_params
    params.permit(target_account_ids: [])
  end
end
