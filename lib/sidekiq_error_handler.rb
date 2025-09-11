
class SidekiqErrorHandler
  BACKTRACE_LIMIT = 3

  # Error handler for exceptions
  def call(exception, context)
    Rails.logger.error({
      event: 'sidekiq_error',
      job_class: context[:job]&.dig('class'),
      job_id: context[:job]&.dig('jid'),
      queue: context[:job]&.dig('queue'),
      retry_count: context[:job]&.dig('retry_count'),
      error_class: exception.class.name,
      error_message: exception.message,
      context: context,
      backtrace: exception.backtrace&.first(10),
      timestamp: Time.current.iso8601
    }.to_json)
  end
end

# Separate class for server middleware
class SidekiqJobMiddleware
  BACKTRACE_LIMIT = 3

  def call(worker, job, queue)
    start_time = Time.current

    Rails.logger.info({
      event: 'sidekiq_job_start',
      worker: worker.class.name,
      queue: queue,
      jid: job['jid'],
      args: job['args'],
      timestamp: start_time.iso8601
    }.to_json)

    yield

    Rails.logger.info({
      event: 'sidekiq_job_success',
      worker: worker.class.name,
      queue: queue,
      jid: job['jid'],
      duration: ((Time.current - start_time) * 1000).round(2),
      timestamp: Time.current.iso8601
    }.to_json)
  rescue Mastodon::HostValidationError => e
    Rails.logger.warn({
      event: 'sidekiq_job_skipped',
      worker: worker.class.name,
      queue: queue,
      jid: job['jid'],
      error: 'HostValidationError',
      timestamp: Time.current.iso8601
    }.to_json)
    # Do not retry
  rescue => e
    Rails.logger.error({
      event: 'sidekiq_job_error',
      worker: worker.class.name,
      queue: queue,
      jid: job['jid'],
      error_class: e.class.name,
      error_message: e.message,
      backtrace: e.backtrace&.first(BACKTRACE_LIMIT),
      duration: ((Time.current - start_time) * 1000).round(2),
      timestamp: Time.current.iso8601
    }.to_json)

    limit_backtrace_and_raise(e)
  ensure
    socket = Thread.current[:statsd_socket]
    socket&.close
    Thread.current[:statsd_socket] = nil
  end

  private

  def limit_backtrace_and_raise(exception)
    if exception.backtrace.length > BACKTRACE_LIMIT
      exception.set_backtrace(exception.backtrace[0, BACKTRACE_LIMIT])
    end
    raise exception
  end
end
