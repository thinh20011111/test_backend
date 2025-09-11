class REST::LifeEventCategorySerializer < ActiveModel::Serializer
  attributes :id, :code, :name, :url, :video_url, :dark_mode_url, :example
  has_many :children, serializer: REST::LifeEventCategorySerializer, if: :show_children?

  def video_url
    object.video_url&.split(',')
  end

  def show_children?
    object.parent_id.nil?
  end
end