# frozen_string_literal: true

class OrderPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    order_owner? || page_admin?
  end

  def create?
    true
  end

  def update?
    page_admin?
  end

  def destroy?
    order_owner? || page_admin?
  end

  private

  def order_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page.page_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

end
