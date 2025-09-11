# frozen_string_literal: true

class Api::V1::Accounts::GeneralInformationController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }
  before_action :require_user!

  def show
    @user_general_information = AccountGeneralInformation.where(account: current_account).first
    render json: @user_general_information, serializer: REST::AccountGeneralInformationSerializer, current_account: current_account
  end

  def update
    if params.key?(:birth_date.to_s) && params.key?(:birth_month.to_s) && params.key?(:birth_year.to_s)
      birth_date = begin
        DateTime.parse "#{params[:birth_date]}/#{params[:birth_month]}/#{params[:birth_year]}"
      rescue
        raise Mastodon::ValidationError, 'Birthday invalid.'
      end
      if birth_date.present? && birth_date > 14.years.ago
        raise Mastodon::ValidationError, 'Bạn không thể cập nhật độ tuổi dưới quy định của nền tảng'
      end
    else
      params.delete(:birth_date)
      params.delete(:birth_month)
      params.delete(:birth_year)
    end

    @user_general_information = AccountGeneralInformation.where(account: current_account).first
    if @user_general_information.nil?
      @user_general_information = AccountGeneralInformation.create!(user_params.merge(account: current_account))
    else
      @place_live = Page.find_by(id: user_params[:place_live_id])
      @hometown = Page.find_by(id: user_params[:hometown_id])
      @address = Province.find_by(name: user_params[:address])
      if (user_params[:place_live_id].present? && @place_live.blank?) || (user_params[:hometown_id].present? && @hometown.blank?) || (user_params[:address].present? && @address.blank?)
        raise Mastodon::ValidationError, 'Chúng tôi không thể nhận dạng vị trí bạn đã chỉ định.'
      end
      @user_general_information.update!(user_params)
      if params.key?(:account_web_link.to_s)
        @user_general_information.account_web_link.destroy_all
        if link_params[:account_web_link].count > 20
          raise Mastodon::ValidationError, 'Chỉ có thể nhập tối đa 20 URL.'
        end
        link_params[:account_web_link].each do |account_web_link|
          @user_general_information.account_web_link.create!(account_web_link)
        end
      end
      if params.key?(:account_social.to_s)
        @user_general_information.account_social.destroy_all
        if link_params[:account_social].count > 20
          raise Mastodon::ValidationError, 'Chỉ có thể nhập tối đa 20 URL.'
        end
        link_params[:account_social].each do |account_social|
          @user_general_information.account_social.create!(account_social)
        end
      end
      current_user.update!(phone_number: user_params[:phone_number])
    end
    current_account.update!(gender: user_params[:gender])
    if display_field_params[:account_display_fields].present?
      display_field = display_field_params[:account_display_fields]
                      .uniq { |field| field['field'] }
      @user_general_information.account_display_fields.upsert_all(display_field, unique_by: :by_information_field)   
    end
    render json: @user_general_information, serializer: REST::AccountGeneralInformationSerializer, current_account: current_account
  end

  private

  def user_params
    params.permit(
      :description,
      :hometown_id,
      :place_live_id,
      :address,
      :gender,
      :birth_date,
      :birth_month,
      :birth_year,
      :other_name,
      :phone_number,
      :account_web_link,
      :account_social
    )
  end

  def link_params
    params.permit(
      account_web_link: [:url],
      account_social: [:text, :social_category_id]
    )
  end

  def display_field_params
    params.permit(
      account_display_fields: [
        :field,
        :visibility,
      ]
    )
  end
end
