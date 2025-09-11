# frozen_string_literal: true

class REST::AccountInformationSerializer < ActiveModel::Serializer
  attributes :id, :username, :acct, :display_name, :update_display_name_at

  has_many :family_members, serializer: REST::FamilyMemberSerializer
  has_one :general_information, serializer: REST::AccountGeneralInformationSerializer
  has_one :account_relationship, serializer: REST::AccountRelationshipSerializer
  has_many :hobbies, serializer: REST::CategoriesSerializer

  def id
    object.id.to_s
  end

  def email
    object.user.email
  end
end
