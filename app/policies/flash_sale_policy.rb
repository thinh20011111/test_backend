# frozen_string_literal: true

class FlashSalePolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    page_admin?
  end

  def destroy?
    page_admin?
  end


  private

  def page_admin?
    record.page.page_accounts.where(account_id: current_account.id, role: :admin).exists?
  end

end
