require "active_support/core_ext/integer/time"
require_relative "../../lib/edusentrix/runtime"

Rails.application.configure do

  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Active Storage: local volume for early staging; amazon (S3-compatible) when configured.
  config.active_storage.service = Edusentrix::Runtime.active_storage_service

  # Cloudflare / Coolify terminate TLS. Enable assume/force SSL unless explicitly disabled.
  config.assume_ssl = Edusentrix::Runtime.assume_ssl?
  config.force_ssl = Edusentrix::Runtime.force_ssl?
  config.ssl_options = {
    redirect: {
      exclude: ->(request) { request.path.in?(%w[/up /ready]) }
    }
  }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  if Edusentrix::Runtime.solid_on_primary?
    # Early single-Postgres Coolify staging. Prefer dedicated DBs before commercial load.
    config.cache_store = :solid_cache_store
    config.active_job.queue_adapter = :solid_queue
  else
    config.cache_store = :solid_cache_store
    config.active_job.queue_adapter = :solid_queue
    config.solid_queue.connects_to = { database: { writing: :queue } }
  end

  # Ignore bad email addresses and do not raise email delivery errors by default.
  # config.action_mailer.raise_delivery_errors = false

  config.action_mailer.default_url_options = {
    host: Edusentrix::Runtime.app_host,
    protocol: (Edusentrix::Runtime.force_ssl? ? "https" : "http")
  }

  # Outbound mail stays inert until EDUSENTRIX_EXTERNAL_DISPATCH=true and SMTP is configured.
  config.action_mailer.delivery_method = ENV.fetch("SMTP_DELIVERY_METHOD", "smtp").to_sym
  config.action_mailer.perform_deliveries = Edusentrix::Runtime.external_dispatch_enabled?

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation is missing).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Host authorization for Cloudflare staging/production hostnames.
  allowed_hosts = ENV.fetch("RAILS_ALLOWED_HOSTS", Edusentrix::Runtime.app_host).split(",").map(&:strip)
  config.hosts = allowed_hosts
  config.host_authorization = {
    exclude: ->(request) { request.path.in?(%w[/up /ready]) }
  }

  # Trust Cloudflare / Coolify proxies when explicitly configured.
  trusted = Edusentrix::Runtime.trusted_proxies
  if trusted.any?
    require "ipaddr"
    config.action_dispatch.trusted_proxies = (
      ActionDispatch::RemoteIp::TRUSTED_PROXIES + trusted.map { |value| IPAddr.new(value) }
    )
  end

  # Action Cable behind reverse proxy (Coolify / Cloudflare).
  config.action_cable.url = ENV["ACTION_CABLE_URL"] if ENV["ACTION_CABLE_URL"].present?
  config.action_cable.allowed_request_origins = Edusentrix::Runtime.cable_allowed_origins
end
