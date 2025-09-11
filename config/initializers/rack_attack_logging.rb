ActiveSupport::Notifications.subscribe(/rack_attack/) do |_name, _start, _finish, _request_id, payload|
  req = payload[:request]

  next unless [:throttle, :blacklist].include? req.env['rack.attack.match_type']

  Rails.logger.warn({
    event: 'rate_limit_hit',
    match_type: req.env['rack.attack.match_type'],
    match_discriminator: req.env['rack.attack.match_discriminator'],
    matched_rule: req.env['rack.attack.matched'],
    ip_address: req.ip,
    method: req.request_method,
    path: req.fullpath,
    user_agent: req.user_agent,
    timestamp: Time.current.iso8601
  }.to_json)
end
