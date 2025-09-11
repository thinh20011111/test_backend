# frozen_string_literal: true

class Auth::ConfirmationsController < Devise::ConfirmationsController
  layout 'auth'

  before_action :set_body_classes
  before_action :require_unconfirmed!

  skip_before_action :require_functional!

  def new
    super
    resource.email = current_user.unconfirmed_email || current_user.email if user_signed_in?
  end

  def show
    self.resource = resource_class.find_by(confirmation_token: params[:confirmation_token])

    if resource.present? && resource.valid_confirmation_token?(params[:otp])
      resource.confirm
      sign_in_and_redirect resource, event: :authentication
    else
      flash[:alert] = 'Invalid OTP code'
      redirect_to new_user_session_path
    end
  end

  def create
    self.resource = resource_class.send_confirmation_instructions(resource_params)

    if successfully_sent?(resource)
      set_flash_message!(:notice, :send_instructions) if is_navigational_format?
      respond_with({}, location: after_resending_confirmation_instructions_path_for(resource_name))
    else
      respond_with(resource)
    end
  end

  private

  def web_url
    'https://sn.emso.vn'
  end

  def require_unconfirmed!
    check_user = resource_class.confirm_by_token(params[:confirmation_token])
    if check_user&.confirmed?
      redirect_to "#{web_url}/login?type=confirmed"
    else
      redirect_to "#{web_url}/login?type=registration"
    end
    # if user_signed_in? && current_user.confirmed? && current_user.unconfirmed_email.blank?
    #   redirect_to(current_user.approved? ? root_path : edit_user_registration_path)
    # end
  end

  def set_body_classes
    @body_classes = 'lighter'
  end

  def after_resending_confirmation_instructions_path_for(_resource_name)
    if user_signed_in?
      if current_user.confirmed? && current_user.approved?
        edit_user_registration_path
      else
        auth_setup_path
      end
    else
      new_user_session_path
    end
  end

  def after_confirmation_path_for(_resource_name, _user)
    # if user.created_by_application && truthy_param?(:redirect_to_app)
    #   user.created_by_application.redirect_uri
    # else
    #   super
    # end

    web_url
  end
end
