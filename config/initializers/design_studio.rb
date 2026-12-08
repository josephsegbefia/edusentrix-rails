# frozen_string_literal: true

# Design Studio is development-oriented. Enable in non-production by default.
# Production requires DESIGN_STUDIO_ENABLED=true explicitly.
module DesignStudio
  module_function

  def enabled?
    return true if ENV["DESIGN_STUDIO_ENABLED"] == "true"
    return false if ENV["DESIGN_STUDIO_ENABLED"] == "false"
    !Rails.env.production?
  end
end
