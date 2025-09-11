# frozen_string_literal: true

class Api::V1::Polls::VotesController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!
  before_action :set_poll

  def create
    VoteService.new.call(current_account, @poll, vote_params[:choices])
    render json: @poll, serializer: REST::PollSerializer
  end

  def update
    old_choices = @poll.votes.where(account: current_account).pluck(:choice)

    vote_params[:choices].each do |choice|
      unless old_choices.include?(choice.to_i)
        @poll.votes.where(account: current_account, choice: Integer(choice)).first_or_create!
      end
    end

    old_choices.each do |old_choice|
      unless vote_params[:choices].include?(old_choice.to_s)
        @vote = @poll.votes.find_by!(account: current_account, poll: @poll, choice: Integer(old_choice))
        @vote.destroy!
      end
    end

    render json: @poll, serializer: REST::PollSerializer
  end

  def list_account
    @accounts = Account.joins(:poll_votes).where(poll_votes: { poll_id: params[:poll_id] }).where(poll_votes: { choice: params[:choice] }).paginate_by_max_id(
      limit_param(DEFAULT_ACCOUNTS_LIMIT),
      params[:max_id],
      params[:since_id]
    )
    render json: @accounts, each_serializer: REST::AccountSerializer
  end

  private

  def set_poll
    @poll = Poll.attached.find(params[:poll_id])
    authorize @poll.status, :show?
  rescue Mastodon::NotPermittedError
    not_found
  end

  def vote_params
    params.permit(choices: [])
  end
end
