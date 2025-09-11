class REST::ShortcutSerializer < ActiveModel::Serializer
  attributes :id, :status
  belongs_to :page, if: :page_type?, serializer: REST::Lightweight::PageSerializer
  belongs_to :group, if: :group_type?, serializer: REST::Lightweight::GroupSerializer

  def page_type?
    object.entity_type == 'Page'
  end

  def group_type?
    object.entity_type == 'Group'
  end
end