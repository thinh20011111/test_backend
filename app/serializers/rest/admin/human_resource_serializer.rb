class REST::Admin::HumanResourceSerializer < ActiveModel::Serializer
  attributes :id, :display_name, :phone_number, :email, :hr_created_at, :hr_updated_at, :admin, :moderator

  has_many :admin_menus, serializer: REST::Admin::MenuSerializer
end
