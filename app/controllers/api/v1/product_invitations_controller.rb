# frozen_string_literal: true

class Api::V1::ProductInvitationsController < Api::BaseController
  before_action -> { authorize_if_got_token! :read, :'read:accounts' }

  def show
    @product = load_products.reorder(product_id: :desc).paginate_by_max_id(
      limit_param(DEFAULT_STATUSES_LIMIT),
      params[:max_id],
      params[:since_id],
      :product_id
    )

    render json: @product, adapter: :json, each_serializer: REST::Product::ProductInvitationSerializer, root: 'data', meta: { total: load_products.count },
           product_relationships: ProductRelationshipsPresenter.new(@product.pluck(:product_id), current_account.id)
  end

  private

  def load_products
    ProductInvitation.where(target_account_id: current_account.id, status: :pending)
  end
end
