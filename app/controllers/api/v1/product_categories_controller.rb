# frozen_string_literal: true

class Api::V1::ProductCategoriesController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:filters' }, only: [:index, :show]
  before_action -> { doorkeeper_authorize! :write, :'write:filters' }, except: [:index, :show]
  before_action :require_user!
  before_action :check_staff!, only: [:update]

  def index
    categories = ProductCategory.select(:id, :text, :parent_category_id, :has_children, :icon, :parent_tree)
    categories = categories.search_by_title(params[:q]) if params[:q].present?
    categories = categories.includes(:product_attributes).reorder(id: :asc).where(parent_category_id: nil)
    render json: categories, each_serializer: REST::Product::ProductCategoriesSerializer
  end

  def product_category_guide
    scope = ProductCategory.all
    scope = scope.search_by_title(params[:q]) if params[:q].present?

    categories = scope.select(:id, :text, :parent_category_id, :has_children, :parent_tree, :icon).page(params[:page]).per(limit_param(20))

    parents = ProductCategory.where(id: categories.pluck(:parent_tree).flatten.uniq)

    render json: categories, adapter: :json, each_serializer: REST::Product::ProductSearchCategoriesSerializer, root: 'data', meta: { total: scope.count }, parents: parents
  end

  def build_tree(categories_by_parent, parent_id = nil, level = 1)
    categories_by_parent[parent_id]&.map do |category|
      {
        id: category.id,
        text: category.text,
        parent_category_id: category.parent_category_id,
        has_children: category.has_children,
        level: level,
        children: build_tree(categories_by_parent, category.id, level + 1),
      }
    end
  end

  def show
    if truthy_param?(:subcategories)
      category = ProductCategory.includes(:product_attributes).where(parent_category_id: params[:id])
      render json: category, each_serializer: REST::Product::ProductCategoriesSerializer
    else
      category = ProductCategory.includes(:product_attributes).find_by!(id: params[:id])
      render json: category, serializer: REST::Product::ProductCategoriesSerializer
    end
  end

  def update
    ActiveRecord::Base.transaction do
      @product_category = ProductCategory.includes(:product_attributes, :brands).find_by!(id: params[:id])
      if params[:attribute].present?
        category_attributes_array = []
        params[:attribute]&.each do |attribute|
          product_attribute = ProductAttribute.find_by!(id: attribute[:id])
          category_attributes_array << {
            product_category_id: @product_category.id,
            product_attribute_id: product_attribute.id,
            position: attribute[:position],
          }
        end
        category_attributes = CategoryAttribute.create!(category_attributes_array)
        CategoryAttribute.where(product_category_id: @product_category.id).where.not(id: category_attributes.pluck(:id)).delete_all
      end

      if params[:brands].present?
        category_brands_array = []
        params[:brands]&.each do |brand_id|
          brand = Brand.find_by!(id: brand_id)
          category_brands_array << {
            product_category_id: @product_category.id,
            brand_id: brand.id,
          }
        end

        category_brands = CategoryBrand.create!(category_brands_array)
        CategoryBrand.where(product_category_id: @product_category.id).where.not(id: category_brands.pluck(:id)).delete_all
      end

      render json: @product_category, serializer: REST::Product::ProductCategoriesSerializer
    end
  end

  def page_detail_product_categories
    product_ids = Product.where(page_id: params[:page_id]).pluck(:id).uniq
    product_categories = ProductCategory.joins(:products).where(products: { id: product_ids }).pluck(:id, :parent_tree).flatten.compact.uniq
    categories_by_parent = ProductCategory.where(id: product_categories).group_by(&:parent_category_id)
    categories = build_tree(categories_by_parent)
    render json: categories
  end

  private

  def cached_results
    cache_collection load_categories, ProductCategory
  end
end
