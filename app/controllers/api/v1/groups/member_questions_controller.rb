# frozen_string_literal: true

class Api::V1::Groups::MemberQuestionsController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :read, :'read:groups' }, only: [:show]
  before_action -> { doorkeeper_authorize! :write, :'write:groups' }, except: [:show]

  before_action :require_user!
  before_action :set_group
  before_action :set_question, only: [:update, :destroy]
  before_action :set_member_questions, only: [:show]

  def show
    # authorize @group, :update?
    render json: @member_questions, each_serializer: REST::GroupMemberQuestionSerializer
  end

  def create
    authorize @group, :update?
    @question = GroupMemberQuestion.create!(question_params.merge(group: @group, account: @current_account))
    GroupActivityLog.create!(account: @current_account, description: "[#{current_user.account_id}] đã thêm câu hỏi thành viên",
                             group: @group, payload: question_params, url: request.original_url, activity_type: 'content_moderation')
    render json: @question, serializer: REST::GroupMemberQuestionSerializer
  end

  def update
    authorize @group, :update?
    @question.update(question_params)
    render json: @question, serializer: REST::GroupMemberQuestionSerializer
  end

  def destroy
    authorize @group, :update?
    @question.destroy
    GroupActivityLog.create!(group: @group, account: @current_account, description: "[#{current_user.account_id}] đã xoá một câu hỏi thành viên",
                             payload: question_params, url: request.original_url, activity_type: 'content_moderation')
    render_empty_success
  end

  private

  def set_group
    @group = Group.find(params[:group_id])
  end

  def set_question
    @question = GroupMemberQuestion.find(params[:question_id])
  end

  def set_member_questions
    @member_questions = GroupMemberQuestion.where(group_id: @group[:id]).all
  end

  def question_params
    params.permit(:question_text, :question_type, options: [])
  end
end
