# frozen_string_literal: true

class Api::V1::Accounts::LifeEventsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :set_account
  before_action :set_life_event, only: [:update, :destroy]

  def index
    if params[:life_event_category]
      @life_event_category = LifeEventCategory.where(id: params[:life_event_category]).or(LifeEventCategory.where(code: params[:life_event_category])).first
      category_ids = [@life_event_category[:id]] + @life_event_category.children.pluck(:id)
    else
      category_ids = LifeEventCategory.pluck(:id)
    end
    @statuses = Status.unscoped.kept.joins(:life_event)
                      .includes(:status_stat, :page, :page_owner, :group, :reblog, :media_attachments, :event, account: [avatar_media: [:frame]],
                                life_event: [life_event_category: [:children], account: [:avatar_media], page: [:avatar_media], place: [:avatar_media]])
                      .where(account: @account, life_event: { life_event_category_id: category_ids })
                      .permitted_for(@account, current_account)
                      .order('life_event.start_date desc')
    if current_account.friends?(@account)
      @statuses = @statuses.where(life_event: { visibility: [:public, :friend] })
    elsif current_account.id != @account.id
      @statuses = @statuses.where(life_event: { visibility: [:public] })
    end

    all_page_ids = @statuses.flat_map do |status|
      [
        status.page_id,
        status.shared_page_id,
        status.share_status_page_id,
        status.life_event&.place_id,
        status.life_event&.page_id,
      ]
    end.compact
    render json: @statuses, each_serializer: REST::Lightweight::StatusSerializer,
           status_relationships: StatusRelationshipsPresenter.new(@statuses.pluck(:id) + @statuses.pluck(:reblog_of_id).compact, current_user&.account_id),
           page_relationships: PageRelationshipsPresenter.new(all_page_ids, current_account.id)
  end

  def update
    if current_account.id == @life_event.account_id
      @life_event.update!(life_event_params)
      render json: @life_event, each_serializer: REST::LifeEventSerializer
    else
      raise Mastodon::NotPermittedError
    end
  end

  def destroy
    if current_account.id == @life_event.account_id
      @life_event.destroy
      DestroyStatusService.new.call(@life_event.status) unless @life_event.status_id.nil?
      render_empty_success
    else
      raise Mastodon::NotPermittedError
    end
  end

  private

  def set_life_event
    @life_event = LifeEvent.find_by!(id: params[:id])
  end

  def set_account
    @account = Account.find(params[:account_id])

    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def life_event_params
    params.permit(:place_id, :page_id, :company, :name, :position, :city, :description, :currently, :start_date, :end_date,
                  :visibility, :concentration1, :concentration2, :concentration3, :attended_for, :degree, :life_event_category_id, :code)
  end
end
