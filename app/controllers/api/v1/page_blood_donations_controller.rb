class Api::V1::PageBloodDonationsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!

  def create
    existing_donation = PageBloodDonation.find_by(page_id: page_blood_donation_params[:page_id])

    if existing_donation
      if existing_donation.status == 'pending'
        raise Mastodon::ValidationError, 'Trang này đang được phê duyệt'
      elsif existing_donation.status == 'approved'
        raise Mastodon::ValidationError, 'Trang này đã đăng ký hiến máu rồi'
      elsif existing_donation.status == 'rejected'
        existing_donation.update(status: :pending)
      end
    else
      @page_blood_donation = PageBloodDonation.create!(page_blood_donation_params.merge(account_id: current_account.id, status: :pending))
    end

    render_empty_success
  end

  private

  def page_blood_donation_params
    params.permit(:page_id, :phone_number, :email)
  end
end
