# frozen_string_literal: true

class Api::V1::Groups::RulesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group
  before_action :set_rules, only: [:show]
  before_action :set_rule, only: [:update, :destroy]

  def create
    authorize @group, :update?
    if @group.group_rules.count >= 10
      raise Mastodon::ValidationError, 'Tối đa 10 quy tắc nhóm' 
    end
    @rule = GroupRule.create!(rules_params.merge(account: current_account, group: @group))
    render json: @rule, serializer: REST::GroupRuleSerializer
  end

  def update
    authorize @group, :update?
  
    @rule.update(rules_params)
    render json: @rule, serializer: REST::GroupRuleSerializer
  end

  def show
    render json: @rules, each_serializer: REST::GroupRuleSerializer
  end

  def destroy
    authorize @group, :update?
    @rule.destroy!
    render_empty_success
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_rule
    @rule = GroupRule.find(params[:rule_id])
  end

  def set_rules
    @rules = GroupRule.where(group_id: @group[:id]).includes([:account]).order(position: :asc, id: :asc).all
  end

  def rules_params
    params.permit(:title, :description, :position)
  end
end
