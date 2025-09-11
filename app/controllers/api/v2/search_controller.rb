# frozen_string_literal: true

class Api::V2::SearchController < Api::BaseController
  include Authorization

  RESULTS_LIMIT = 5

  before_action -> { doorkeeper_authorize! :read, :'read:search' }
  before_action :require_user!

  def index
    results = search_results
    @search = Search.new(results)
    status_ids = status_page_ids = status_account_ids = []
    results[:statuses].each do |status|
      status_ids << status.id
      status_page_ids.push(status.page_id, status.page_owner_id)
      status_account_ids << status.account_id
    end
    render json: @search, serializer: REST::SearchSerializer, type: params[:type],
           account_relationships: AccountRelationshipsPresenter.new(results[:accounts].pluck(:id) + status_account_ids.compact, current_account[:id]),
           status_relationships: StatusRelationshipsPresenter.new(status_ids.compact, current_account[:id]),
           page_relationships: PageRelationshipsPresenter.new(results[:pages].pluck(:id) + status_page_ids.compact, current_account[:id]),
           group_relationships: GroupRelationshipsPresenter.new(results[:groups].pluck(:id), current_account[:id])
  end

  def search_mention
    results = search_mention_results
    @search = Search.new(results)

    render json: @search, serializer: REST::SearchSerializer, type: %w(accounts pages groups),
           account_relationships: AccountRelationshipsPresenter.new(results[:accounts].pluck(:id), current_account[:id]),
           status_relationships: StatusRelationshipsPresenter.new(results[:statuses].pluck(:id), current_account[:id]),
           page_relationships: PageRelationshipsPresenter.new(results[:pages].pluck(:id), current_account[:id]),
           group_relationships: GroupRelationshipsPresenter.new(results[:groups].pluck(:id), current_account[:id])
  end

  def search_suggest
    a = StatusesIndex.suggest(suggestions: {
                                text: 's',
      completion: {
        field: 'text',
      },
                              }).suggest
  end

  private

  def search_results
    SearchService.new.call(
      params[:q],
      current_account,
      limit_param(RESULTS_LIMIT),
      search_params.merge(resolve: truthy_param?(:resolve), exclude_unreviewed: truthy_param?(:exclude_unreviewed), moment: truthy_param?(:moment))
    )
  end

  def search_mention_results
    SearchMentionService.new.call(
      params[:q],
      current_account,
      limit_param(RESULTS_LIMIT),
      search_params.merge(resolve: truthy_param?(:resolve), exclude_unreviewed: truthy_param?(:exclude_unreviewed))
    )
  end

  def search_params
    params.permit(:offset, :min_id, :max_id, :account_id, :status_type, :page_type, :page_purpose, :page_id, :sort_by, :public_group, :your_group, :in_group, :created_year, type: [])
  end
end
