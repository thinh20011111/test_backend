
module Loggable
  extend ActiveSupport::Concern

  private

  def log_service_start(service_name, params = {})
    Rails.logger.info({
      event: 'service_start',
      service: service_name,
      params: params,
      timestamp: Time.current.iso8601
    }.to_json)
  end

  def log_service_success(service_name, result = {})
    Rails.logger.info({
      event: 'service_success',
      service: service_name,
      result: result,
      timestamp: Time.current.iso8601
    }.to_json)
  end

  def log_service_error(service_name, error)
    Rails.logger.error({
      event: 'service_error',
      service: service_name,
      error_class: error.class.name,
      error_message: error.message,
      backtrace: error.backtrace&.first(3),
      timestamp: Time.current.iso8601
    }.to_json)
  end
end
