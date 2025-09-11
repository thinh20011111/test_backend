# frozen_string_literal: true

class DeliveryAddressPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    delivery_address_owner?
  end

  def destroy?
    delivery_address_owner?
  end

  private

  def delivery_address_owner?
    record.account_id == current_account.id
  end
end
