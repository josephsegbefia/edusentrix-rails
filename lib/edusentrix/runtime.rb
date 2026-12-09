# frozen_string_literal: true

module Edusentrix
  # Runtime switches for container/Coolify staging and production.
  # Safe to require from config/environments/* (before initializers).
  module Runtime
    module_function

    def env_name
      ENV.fetch("RAILS_ENV", "development")
    end

    # Explicit deploy identity. Staging runs with RAILS_ENV=production plus
    # EDUSENTRIX_DEPLOY_ENV=staging so production-grade settings stay on while
    # indexing, Dev Lab, and shared-secret reuse stay off.
    def deploy_env
      explicit = ENV["EDUSENTRIX_DEPLOY_ENV"].to_s.strip.downcase
      return explicit if explicit.present?
      return "staging" if env_name.to_s.in?(%w[staging stage])
      return "production" if env_name.to_s == "production"

      env_name.to_s
    end

    def staging?
      deploy_env == "staging"
    end

    def production_deploy?
      deploy_env == "production"
    end

    def production_like?(env = env_name)
      env.to_s.in?(%w[production staging stage]) || staging?
    end

    # Public search indexing only for the real production deploy identity.
    def public_indexing?
      production_deploy? && !staging?
    end

    # Early Coolify staging may use a single Postgres until multi-DB is provisioned.
    def solid_on_primary?
      ENV["EDUSENTRIX_SOLID_ON_PRIMARY"] == "true"
    end

    def external_dispatch_enabled?
      ENV["EDUSENTRIX_EXTERNAL_DISPATCH"] == "true"
    end

    def app_host
      ENV.fetch("APP_HOST", ENV.fetch("HOST", "example.com"))
    end

    def force_ssl?
      return false if ENV["EDUSENTRIX_FORCE_SSL"] == "false"
      return true if ENV["EDUSENTRIX_FORCE_SSL"] == "true"

      production_like?
    end

    def assume_ssl?
      return false if ENV["EDUSENTRIX_ASSUME_SSL"] == "false"
      return true if ENV["EDUSENTRIX_ASSUME_SSL"] == "true"

      force_ssl?
    end

    def cable_allowed_origins
      raw = ENV["ACTION_CABLE_ALLOWED_REQUEST_ORIGINS"].to_s
      return default_cable_origins if raw.blank?

      raw.split(",").map(&:strip).reject(&:blank?)
    end

    def default_cable_origins
      host = app_host
      [ "https://#{host}", "http://#{host}" ]
    end

    def active_storage_service
      explicit = ENV["ACTIVE_STORAGE_SERVICE"].presence
      return explicit.to_sym if explicit

      if production_like? && ENV["S3_BUCKET"].present?
        :amazon
      else
        :local
      end
    end

    # Comma-separated CIDRs or IPs for Cloudflare / Coolify reverse proxies.
    # Empty means Rails default trusted-proxy behaviour.
    def trusted_proxies
      ENV.fetch("RAILS_TRUSTED_PROXIES", "").split(",").map(&:strip).reject(&:blank?)
    end
  end
end
