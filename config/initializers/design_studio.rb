# frozen_string_literal: true

# Design Studio is development-oriented.
# Staging and production are always denied (same posture as Dev Lab).
# Explicit DESIGN_STUDIO_ENABLED=true only applies in development/test.
module DesignStudio
  STAGING_ENV_NAMES = %w[staging stage].freeze

  module_function

  def enabled?(env: Rails.env)
    return false if production_like?(env)
    return false unless env.development? || env.test?

    return true if ENV["DESIGN_STUDIO_ENABLED"] == "true"
    return false if ENV["DESIGN_STUDIO_ENABLED"] == "false"

    env.development? || env.test?
  end

  def production_like?(env = Rails.env)
    env.production? || STAGING_ENV_NAMES.include?(env.to_s)
  end
end
