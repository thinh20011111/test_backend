# frozen_string_literal: true

class REST::AccountGeneralInformationSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :description, :address
  attribute :gender, if: :show_gender?
  attribute :birth_date, if: :show_birth_date?
  attribute :birth_month, if: :show_birth_month?
  attribute :birth_year, if: :show_birth_year?
  attribute :other_name, if: :show_other_name?
  attribute :phone_number, if: :show_phone_number?
  belongs_to :place_live, serializer: REST::Lightweight::PageSerializer, if: :show_place_live?
  belongs_to :hometown, serializer: REST::Lightweight::PageSerializer, if: :show_hometown?
  has_many :account_display_fields, serializer: REST::AccountDisplayFieldSerializer, if: :owner?
  has_many :account_web_link, serializer: REST::AccountWebLinkSerializer, if: :show_account_web_link?
  has_many :account_social, serializer: REST::AccountSocialSerializer, if: :show_account_social?

  def owner?
    instance_options[:current_account].id == object.account.id
  end

  def show_gender?
    owner? || show_field(:gender)
  end

  def show_birth_date?
    owner? || show_field(:birth_date)
  end

  def show_birth_month?
    owner? || show_field(:birth_month)
  end

  def show_birth_year?
    owner? || show_field(:birth_year)
  end

  def show_other_name?
    owner? || show_field(:other_name)
  end

  def show_phone_number?
    owner? || show_field(:phone_number)
  end

  def show_place_live?
    owner? || show_field(:place_live_id)
  end

  def show_hometown?
    owner? || show_field(:hometown_id)
  end

  def show_account_web_link?
    owner? || show_field(:account_web_link)
  end

  def show_account_social?
    owner? || show_field(:account_social)
  end

  def show_field(field)
    visibility = ['public']
    if object.account.friends?(instance_options[:current_account])
      visibility << 'friend'
    end
    object.account_display_fields.find { |item| item.field == field.to_s && visibility.include?(item.visibility)}
  end
end
