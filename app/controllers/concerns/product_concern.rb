# frozen_string_literal: true

module ProductConcern
  extend ActiveSupport::Concern

  def validate_data_input!
    product_category = if @product.present?
                         ProductCategory.find_by!(id: @product.product_category_id)
                       else
                         ProductCategory.find_by!(id: product_params[:product][:product_category_id])
                       end

    if product_params[:product][:brand_id].present? && !product_category.brands.pluck(:id).include?(product_params[:product][:brand_id].to_i)
      raise Mastodon::ValidationError, 'Dữ liệu brand không hợp lệ'
    end

    if product_params[:product_options_attributes].present?
      option1 = product_params[:product_options_attributes].first
      option2 = product_params[:product_options_attributes].second
      if product_params[:product_options_attributes].count == 1
        product_params[:product_variants_attributes]&.each do |variant|
          if option1.present? && option1[:values].include?(variant[:option1]) && variant[:option2].nil?
            true
          else
            raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ'
          end
        end
      else
        product_params[:product_variants_attributes]&.each do |variant|
          if option1.present? && option2.present? && option1[:values].include?(variant[:option1]) && option2[:values].include?(variant[:option2])
            true
          else
            raise Mastodon::ValidationError, 'Dữ liệu không hợp lệ'
          end
        end
      end
    end
  end

  def validate_data_product_attributes!
    product_category = if @product.present?
                         ProductCategory.find_by!(id: @product.product_category_id)
                       else
                         ProductCategory.find_by!(id: product_params[:product][:product_category_id])
                       end

    attribute_ids = product_params[:product_attribute_informations_attributes]&.map { |attribute| attribute[:product_attribute_id] }
    product_attributes = product_category.product_attributes.includes(:product_attribute_values).where(id: attribute_ids)

    product_params[:product_attribute_informations_attributes]&.each do |attribute|
      product_attribute = product_attributes.find { |attr| attr.id == attribute[:product_attribute_id] }
      if product_attribute.data_type == 'string' && attribute[:unit].present? && !product_attribute.list_units.include?(attribute[:unit])
        raise Mastodon::ValidationError, 'Giá trị đơn vị của thuộc thuộc tính sản phẩm không hợp lệ'
      end

      next unless product_attribute.data_type == 'options'
      if attribute[:value].present? && attribute[:value].size > product_attribute.count_values
        raise Mastodon::ValidationError, 'Số lượng giá trị thuộc tính quá giới hạn'
      end
      values = product_attribute.product_attribute_values.pluck(:value)
      attribute[:value]&.each do |value|
        if values.include?(value)
          true
        else
          raise Mastodon::ValidationError, 'Giá trị thuộc tính sản phẩm không hợp lệ'
        end
      end
    end
  end
end
