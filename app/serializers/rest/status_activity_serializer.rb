class REST::StatusActivitySerializer < ActiveModel::Serializer
  attributes :id, :name, :url, :data_type 
  belongs_to :parent, serializer: REST::StatusActivitySerializer
end