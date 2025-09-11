# frozen_string_literal: true

class Api::V1::Accounts::AboutsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:statuses' }
  before_action :set_account, only: [:index]

  def index
    render json: @account, serializer: REST::AccountInformationSerializer,
           current_account: current_account,
           account_relationships: AccountRelationshipsPresenter.new((@account.family_members.pluck(:partner_id) + [@account.account_relationship&.partner_id, @account.id]).compact, current_account.id)
  end

  def validate_phone_number
    if params[:phone_number]
      if params[:phone_number].length < 10
        raise Mastodon::ValidationError, 'Số điện thoại phải lớn hơn 10 ký tự'
      end
      if params[:phone_number].length > 15
        raise Mastodon::ValidationError, 'Số điện thoại phải nhỏ hơn 15 ký tự'
      end
      unless params[:phone_number].match?(User::NUMBER_REGEX)
        raise Mastodon::ValidationError, 'Số điện thoại không đúng định dạng'
      end

      @user = User.find_by(phone_number: params[:phone_number])
      if @user
        raise Mastodon::ValidationError, 'Số điện thoại đã tồn tại'
      end
    end
    render_empty_success
  end

  private

  def set_account
    @account = Account.includes(:general_information, :hobbies, :user, account_relationship: [partner: [avatar_media: [:frame]]], family_members: [:family_relationship_category, account: [avatar_media: [:frame]], partner: [avatar_media: [:frame]]]).find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end
end
