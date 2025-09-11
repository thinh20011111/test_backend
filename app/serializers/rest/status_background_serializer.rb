class REST::StatusBackgroundSerializer < ActiveModel::Serializer
  attributes :id, :name, :url,:style, :category_name
end