class REST::StatusTargetSerializer < ActiveModel::Serializer
  attributes :content, :color, :target_status
end
