class Api::V1::Suggestions::PageController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }, only: [:show]
  before_action :require_user!, only: [:show]

  def show
    @pages = load_pages
    render json: @pages, each_serializer: REST::Lightweight::PageSerializer, page_relationships: PageRelationshipsPresenter.new(@pages.pluck(:id), current_user&.account_id)
  end

  private

  def load_pages
    cached_page_suggestion
  end

  def cached_page_suggestion()
    eager_loaded_relations = [:banner_status,
                              :page_categories_pages,
                              :page_categories,
                              :avatar_status,
                              banner: [:frame, status_media: [:status_stat]],
                              avatar_media: [:frame, status_media: [:status_stat]]
                            ]
    result = cache_collection_post page_suggestion, Page, eager_loaded_relations, 'page', current_account.id
    result = cache_collection_post page_suggestion, Page, eager_loaded_relations, 'page', current_account.id if result.empty?
    result
  end

  def page_suggestion
    account_page_suggestion.get(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      params[:min_id],
      params[:offset]
    )
  end

  def account_page_suggestion
    PageSuggestion.new(current_account)
  end
end
