# frozen_string_literal: true
class Api::V1::ProductAttributesController < Api::BaseController
  include Authorization
  include RoutingHelper
  before_action :require_user!
  before_action :check_staff!, only: [:create, :update, :destroy]
  before_action :set_attribute, only: [:show, :update, :destroy, :custom_attribute_value]

  def index
    count = load_attributes.count
    @list_attribute = cache_collection_paginated_by_id(load_attributes,
                                                       ProductAttribute,
                                                       limit_param(DEFAULT_STATUSES_LIMIT),
                                                       params_slice(:max_id, :since_id, :min_id, :offset)
                                                      )

    render json: @list_attribute, adapter: :json, each_serializer: REST::Product::ProductAttributeSerializer,
           root: 'data', meta: { total: count }
  end

  def show
    render json: @attribute, serializer: REST::Product::ProductAttributeSerializer
  end

  def create
    @attribute = ProductAttribute.create!(product_attribute_params)
    render json: @attribute, serializer: REST::Product::ProductAttributeSerializer
  end

  def update
    ProductAttributeValue.where(product_attribute_id: @attribute.id, is_default: true).delete_all
    @attribute.update!(product_attribute_params)
    render json: @attribute, serializer: REST::Product::ProductAttributeSerializer
  end

  def custom_attribute_value
    if current_user.staff?
      raise Mastodon::ValidationError, 'Admin không cập nhật ở api này'
    else
      default_values = ProductAttributeValue.where(product_attribute_id: @attribute.id).pluck(:value)
      if default_values.include?(params[:value])
        raise Mastodon::ValidationError, 'Giá trị thuộc tính đã có sẵn'
      else
        custom_attribute_value = ProductAttributeValue.create!(account_id: current_account.id, product_attribute_id: @attribute.id, value: params[:value], is_default: false)
        render json: custom_attribute_value, serializer: REST::Product::ProductAttributeValueSerializer
      end
    end
  end

  def update_attribute_value
    attribute_value = ProductAttributeValue.find_by!(id: params[:attribute_value_id])
    attribute_value.update!(value: params[:value])
    render json: attribute_value, serializer: REST::Product::ProductAttributeValueSerializer
  end

  def delete_attribute_value
    attribute_value = ProductAttributeValue.find_by!(id: params[:attribute_value_id])
    if current_account.id == attribute_value.account_id
      attribute_value.destroy!
      render_empty_success
    else
      raise Mastodon::ValidationError, 'Không thể xóa giá trị thuộc tính này'
    end
  end

  def destroy
    @attribute.destroy!
    render_empty_success
  end

  private

  def set_attribute
    @attribute = ProductAttribute.find_by(id: params[:id])
  end

  def product_attribute_params
    params.permit(
      :name,
      :code,
      :data_type,
      :count_values,
      list_units: [],
      product_attribute_values_attributes: [
        :id,
        :value,
      ]
    )
  end

  def load_attributes
    cached_attributes
  end

  def cached_attributes
    attributes = ProductAttribute.order(name: :asc)
    attributes = attributes.merge(ProductAttribute.search_by_title(params[:q])) if params[:q]
    attributes
  end
end
