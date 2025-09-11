# frozen_string_literal: true

class Api::V1::Accounts::FamilyRelationshipsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read }
  before_action :require_user!
  before_action :set_account
  PAGE_SIZE = 20
  def show
    @family_relationships = load_family_relationships
    render json: @family_relationships, each_serializer: REST::FamilyMemberSerializer
  end

  private

  def set_account
    @account = Account.find(params[:account_id])
    raise ActiveRecord::RecordNotFound if @account.blocking?(current_account) || current_account.blocking?(@account)
  end

  def load_family_relationships
    visibilities = [:public]
    visibilities += [:private, :friend] if @account[:id] == current_account[:id]
    visibilities << :friend if @account.friends?(current_account)
    @account.family_members.where(visibility: visibilities, status: [:pending, :approved]).reorder(id: :desc).page(params[:page]).per(PAGE_SIZE)
  end
end
