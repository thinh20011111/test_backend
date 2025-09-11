# frozen_string_literal: true

class REST::LifeEventSerializer < ActiveModel::Serializer
  attributes :id, :status_id, :name, :start_date, :end_date, :default_media_url, :school_type, :icon_url, :company, :position,
             :city, :description, :currently, :visibility, :concentration1, :concentration2, :concentration3,
             :attended_for, :degree

  belongs_to :page, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :place, serializer: REST::Lightweight::LitePageSerializer
  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :partner, serializer: REST::Lightweight::AccountSerializer
  belongs_to :life_event_category, serializer: REST::LifeEventCategorySerializer

  def id
    object.id.to_s
  end

  def status_id
    object.status_id.to_s
  end

  def attributes(*args)
    super.reject { |_k, v| v.blank? }
  end
end
