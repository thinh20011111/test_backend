# frozen_string_literal: true

class Api::Admin::StatisticsController < Api::BaseController
  include Authorization
  include RoutingHelper

  before_action -> { doorkeeper_authorize! :write }, except: [:show]
  before_action :require_user!
  before_action :check_staff!

  def dashboard
    date_param = params['date'].to_i.nonzero? || 1
    start_date = date_param.days.ago.to_date
    end_date = Time.now.utc
    min_id = Mastodon::Snowflake.id_at(start_date.to_time.to_i)
    max_id = Mastodon::Snowflake.id_at(end_date.to_time.to_i)
    statistics = Status.unscoped.kept.where(id: min_id..max_id, in_reply_to_id: nil).group(:post_type).count
    user_count = Account.where(id: start_date..end_date).count
    data = statistics.transform_keys { |key| key.nil? ? 'status' : key }
    if user_count > 0
      data['user'] = user_count
    end
    render json: data
  end
end
