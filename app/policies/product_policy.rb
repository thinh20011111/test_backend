# frozen_string_literal: true

class ProductPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    product_owner? || page_admin?
  end

  def destroy?
    product_owner?
  end

  private

  def product_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page.page_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

end
