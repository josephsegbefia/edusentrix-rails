# frozen_string_literal: true

require_relative "../../lib/edusentrix/request_context_middleware"

Rails.application.config.middleware.use Edusentrix::RequestContextMiddleware

Rails.application.config.filter_parameters += [
  :password, :password_confirmation, :otp, :otp_code, :session_token,
  :authorization, :access_token, :refresh_token, :phone, :primary_phone_e164
]

Rails.application.config.to_prepare do
  Authorization::PermissionCatalogue.keys
  Authorization::RoleCatalogue.keys
end
