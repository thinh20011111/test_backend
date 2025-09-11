# frozen_string_literal: true

class AccountResumePolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    resume_owner?
  end

  def destroy?
    resume_owner?
  end

  private

  def resume_owner?
    record.account_id == current_account.id
  end

end
