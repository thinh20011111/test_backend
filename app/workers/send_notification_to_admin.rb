# frozen_string_literal: true

class SendNotificationToAdmin
  include Sidekiq::Worker
  include Sidekiq::Status::Worker
  sidekiq_options queue: 'push'

  def perform(error_json, request_json, params_json, account_id)
    error = JSON.parse(error_json)
    request = JSON.parse(request_json)
    params = JSON.parse(params_json)

    User.staff.includes(:account).find_each do |user|
      AdminMailer.new_error(user.account, error, request, params, account_id).deliver_now
    end
  rescue ActiveRecord::RecordNotFound
    true
  end
end
