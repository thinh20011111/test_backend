# frozen_string_literal: true

class Api::V1::ProvincesController < Api::BaseController
  include Authorization

  before_action -> { authorize_if_got_token! :read, :'read:statuses' }, only: :index

  def index
    provinces = Page.joins(:page_categories).where(page_categories: { id: 3435 }).where(address: nil).all.reorder(title: :asc)
    provinces = provinces.merge(Page.search_by_title(params[:q])) if params[:q]
    provinces = cache_collection(provinces, Page, [:avatar_media, :avatar_attachment, :page_categories, :banner])
    render json: provinces, each_serializer: REST::Lightweight::PageSerializer
  end
end
