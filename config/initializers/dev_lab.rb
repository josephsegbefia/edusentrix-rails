# frozen_string_literal: true

# Dev Lab is a development testing portal — never a production surface.
# Requires Rails.env.development? (or test for automated checks) AND DEV_LAB_ENABLED=true.
# Production/staging are always denied. Controllers also require request.local?.
module DevLab
  STAGING_ENV_NAMES = %w[staging stage].freeze

  module_function

  def enabled?(env: Rails.env)
    return false if production_like?(env)
    return false unless env.development? || env.test?
    ENV["DEV_LAB_ENABLED"] == "true"
  end


  def production_like?(env = Rails.env)
    env.production? || STAGING_ENV_NAMES.include?(env.to_s)
  end

  def ensure_enabled!
    raise SecurityError, "Dev Lab is disabled" unless enabled?
  end
end
