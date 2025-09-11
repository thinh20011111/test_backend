class Api::Admin::PageBloodDonationsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!
  before_action :set_blood_donation, only: [:show, :update]

  def index
    @blood_donation = load_blood_donations.page(params[:page]).per(limit_param(20))
    render json: @blood_donation, adapter: :json, each_serializer: REST::Page::PageBloodDonationSerializer,
           root: 'data', meta: { total: load_blood_donations.count }
  end

  def show
    render json: @blood_donation, serializer: REST::Page::PageBloodDonationSerializer
  end

  def update
    if @blood_donation.status == 'pending' && params[:status] == 'approved'
      @blood_donation.update!(status: :approved, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
    elsif @blood_donation.status == 'pending' && params[:status] == 'rejected'
      if params[:note].nil?
        render json: { message: 'error', error: true, reason: 'Lý do từ chối không được để trống.' }, status: 422
      else
        @blood_donation.update!(status: :rejected, note: params[:note], from_account_id: current_account.id, account_approve_id: current_account.id)
      end
    else
      raise Mastodon::NotPermittedError
    end
    # LocalNotificationWorker.new.perform(@blood_donation.account_id, @blood_donation.id, @blood_donation.class.name, :verification_blood_donation)
    LocalNotificationProducer.call({ receiver_account_id: @blood_donation.account_id, activity_id: @blood_donation.id, activity_class_name: @blood_donation.class.name, type: :verification_blood_donation })
    render json: @blood_donation, serializer: REST::Page::PageBloodDonationSerializer
  end

  private

  def set_blood_donation
    @blood_donation = PageBloodDonation.find_by!(id: params[:id])
  end

  def load_blood_donations
    @blood_donation = PageBloodDonation.reorder(id: :desc)
    @blood_donation = @blood_donation.merge(PageBloodDonation.where(status: params[:status])) if params[:status]
    @blood_donation
  end
end
