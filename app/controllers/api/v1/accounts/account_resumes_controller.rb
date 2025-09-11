# frozen_string_literal: true

class Api::V1::Accounts::AccountResumesController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:accounts' }
  before_action :set_resume, only: [:show, :update, :destroy]

  def index
    @resume = load_account_resume
    render json: @resume, each_serializer: REST::AccountResumeSerializer
  end

  def show
    render json: @resume, serializer: REST::AccountResumeSerializer
  end

  def create
    @resume = AccountResume.create!(resume_params.merge(account_id: current_account.id))
    render json: @resume, serializer: REST::AccountResumeSerializer
  end

  def update
    authorize @resume, :update?
    @resume.update!(resume_params)
    render json: @resume, serializer: REST::AccountResumeSerializer
  end

  def destroy
    authorize @resume, :update?
    @resume.destroy!
    render_empty_success
  end

  private

  def resume_params
    params.permit(:title, :account_information, :template)
  end

  def set_resume
    @resume = AccountResume.find_by!(id: params[:id])
  end

  def load_account_resume
    @resume = AccountResume.where(account_id: current_account.id)
    @resume = @resume.reorder(id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id]
    )
  end
end