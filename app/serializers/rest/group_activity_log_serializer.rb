class REST::GroupActivityLogSerializer < ActiveModel::Serializer
  include RoutingHelper
  attributes :id, :activity_type, :created_at, :note, :description, :title, :entity_id, :entity_type, :type

  belongs_to :account, serializer: REST::Lightweight::AccountSerializer
  belongs_to :partner, serializer: REST::Lightweight::AccountSerializer
  
  def title
    entity_name(object.entity_type)
  end

  def type
    object.entity_type
  end

  def entity_id
    object.entity_id.to_s
  end

  def entity_name(entity_type)
    case entity_type
    when 'post'
      'bài viết'
    else
      entity_type
    end
  end
end