# frozen_string_literal: true

class Api::V1::Trends::TagsController < Api::BaseController
  before_action :set_tags

  def index
    render json: @tags, each_serializer: REST::TagSerializer
  end

  private

  def set_tags
    @tags = begin
      if Setting.trends
        scope = Tag.trendable.where(momentable: true).order(max_score: :desc, last_status_at: :desc)
        scope.page(params[:page]).per(limit_param(DEFAULT_STATUSES_LIMIT))
      else
        []
      end
    end
  end
end
