# frozen_string_literal: true

class REST::Admin::Lightweight::AccountSerializer < ActiveModel::Serializer
  attributes :id, :username, :domain, :created_at, :display_name, :username,
             :email, :ip, :role, :confirmed, :suspended,
             :silenced, :disabled, :approved, :locale,
             :current_sign_in_at, :identity_verification, :certified

  def id
    object.id.to_s
  end

  def email
    object.user_email
  end

  def ip
    object.user_current_sign_in_ip.to_s.presence
  end

  def role
    object.user_role
  end

  def suspended
    object.suspended?
  end

  def silenced
    object.silenced?
  end

  def confirmed
    object.user_confirmed?
  end

  def disabled
    object.user_disabled?
  end

  def approved
    object.user_approved?
  end

  def account
    object
  end

  def locale
    object.user_locale
  end

  def last_sign_in_at
    object.user.last_sign_in_at
  end

  def current_sign_in_at
    object.user.current_sign_in_at
  end
end
