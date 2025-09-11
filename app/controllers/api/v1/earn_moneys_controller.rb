# frozen_string_literal: true

class Api::V1::EarnMoneysController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def create
    unless current_account.identity_verification
      raise Mastodon::ValidationError, 'Tài khoản cần xác minh danh tính'
    end

    if params[:entity_type] == 'Account'
      @entity = current_account
      # unless @entity.followers_count >= 5 && @entity.created_at < 30.days.ago
      #   raise Mastodon::ValidationError, 'Chưa đủ điều kiện bật tính năng kiếm tiền'
      # end
    elsif params[:entity_type] == 'Page'
      @entity = Page.find_by!(id: params[:entity_id])

      unless @entity.identity_verification
        raise Mastodon::ValidationError, 'Page chưa được xác thực'
      end
      raise Mastodon::ValidationError, 'Không phải chủ page' unless PageAccount.where(page_id: params[:entity_id], account_id: current_account.id, role: :owner).exists?

      # unless @entity.page_accounts.where(account_id: current_account.id, role: :admin).exists? && @entity.follow_count >= 5 && @entity.created_at < 30.days.ago
      #   raise Mastodon::ValidationError, 'Chưa đủ điều kiện bật tính năng kiếm tiền'
      # end
    elsif params[:entity_type] == 'Group'
      @entity = Group.find_by!(id: params[:entity_id])
      unless @entity.group_accounts.where(account_id: current_account.id, role: :admin).exists? && @entity.member_count >= 5 && @entity.created_at < 30.days.ago
        raise Mastodon::ValidationError, 'Chưa đủ điều kiện bật tính năng kiếm tiền'
      end
    end

    @earn_money = EarnMoney.where(account_id: current_account.id, entity_id: @entity.id).first_or_create(status: :pending,
                                    account_id: current_account.id,
                                    entity_id: @entity.id,
                                    entity_type: @entity.class.name)
    render json: @earn_money, serializer: REST::EarnMoneySerializer
  end

  def update
    earn_money = EarnMoney.find_by!(id: params[:id]).update(status: :pending)
    render_empty_success
  end

  # def check_status
  #   return EarnMoney.where(account_id: current_account.id,
  #                          entity_id: params[:entity_id],
  #                          entity_type: params[:entity_type],
  #                          status: :pending
  #                          ).exists?
  # end
end