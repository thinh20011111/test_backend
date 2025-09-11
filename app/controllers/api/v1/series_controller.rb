# frozen_string_literal: true

class Api::V1::SeriesController < Api::BaseController
  include Authorization
  before_action -> { doorkeeper_authorize! :read, :'read:lists' }
  before_action :require_user!
  before_action :set_series, except: [:index, :create, :show]

  def follow
    @series_follower = SeriesFollow.where(series_id: @series.id, account_id: current_account.id).first_or_initialize
    unless @series_follower.persisted?
      @series_follower.save
    end
    render_empty_success
  end

  def show
    @series = Series.find(params[:id])
    render json: @series, serializer: REST::SeriesSerializer, series_relationships: SeriesRelationshipsPresenter.new([@series.id], current_account.id)
  end

  def unfollow
    @series_follower = SeriesFollow.find_by!(series_id: @series.id, account_id: current_account.id)
    @series_follower.destroy!
    render_empty_success 
  end

  private

  def set_series
    @series = Series.find(params[:series_id])
  end
end
