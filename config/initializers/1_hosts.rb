# frozen_string_literal: true

port     = ENV.fetch('PORT') { 3000 }
host     = ENV.fetch('LOCAL_DOMAIN') { "localhost:#{port}" }
web_host = ENV.fetch('WEB_DOMAIN') { host }
media_host = ENV.fetch('MEDIA_DOMAIN') { host }
lab_host = ENV.fetch('LAB_DOMAIN') { host }
alternate_domains = ENV.fetch('ALTERNATE_DOMAINS') { '' }.split(/\s*,\s*/)

Rails.application.configure do
  https = Rails.env.production? || ENV['LOCAL_HTTPS'] == 'true'

  config.x.local_domain = host
  config.x.web_domain   = web_host
  config.x.media_domain = media_host
  config.x.use_https    = https
  config.x.use_s3       = ENV['S3_ENABLED'] == 'true'
  config.x.use_swift    = ENV['SWIFT_ENABLED'] == 'true'

  config.x.alternate_domains = alternate_domains

  config.action_mailer.default_url_options = { host: host, protocol: web_host ? 'https://' : 'http://', trailing_slash: false }

  config.x.streaming_api_base_url = ENV.fetch('STREAMING_API_BASE_URL') do
    if Rails.env.production?
      "ws#{https ? 's' : ''}://#{web_host}"
    else
      "ws://#{ENV['REMOTE_DEV'] == 'true' ? host.split(':').first : 'localhost'}:4000"
    end
  end

  unless Rails.env.test?
    config.hosts << host if host.present?
    config.hosts << web_host if web_host.present?
    config.hosts << media_host if media_host.present?
    config.hosts << lab_host if lab_host.present?
    config.hosts << "pt3.emso.vn"
    config.hosts << "pt.emso.vn"
    config.hosts << "sn-web"
    config.hosts << "prod-marketplace"
    config.hosts << "prod-web"
    config.hosts << "localhost"
    config.hosts.concat(alternate_domains) if alternate_domains.present?
    config.host_authorization = { exclude: ->(request) { request.path == '/health' } }
  end
end
