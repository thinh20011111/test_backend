# frozen_string_literal: true

module AddressConcern
  extend ActiveSupport::Concern

  def check_address!
    if params[:province_id].present?
      province = Province.find_by(id: params[:province_id])
      raise Mastodon::ValidationError, 'Địa chỉ không chính xác' if province.blank?
    end

    if params[:district_id].present? && province.present?
      district = District.find_by(province_id: province.province_id, id: params[:district_id])
      raise Mastodon::ValidationError, 'Địa chỉ không chính xác' if district.blank?
    end

    if params[:ward_id].present? && district.present?
      ward = Ward.find_by(district_id: district.district_id, id: params[:ward_id])
      raise Mastodon::ValidationError, 'Địa chỉ không chính xác' if ward.blank?
    end

    true
  end
end
