# frozen_string_literal: true

class CoursePolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def update?
    if record.page_owner_id.nil?
      course_owner?
    else
      page_admin? || course_owner?
    end
  end

  def destroy?
    course_owner?
  end

  private

  def course_owner?
    record.account_id == current_account.id
  end

  def page_admin?
    record.page_owner.page_accounts.where(account_id: current_account.id, role: [:admin, :moderator, :owner]).exists?
  end
end
