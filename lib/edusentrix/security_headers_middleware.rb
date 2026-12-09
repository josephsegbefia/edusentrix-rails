# frozen_string_literal: true

module Edusentrix
  # Staging/production response hardening applied outside individual controllers.
  class SecurityHeadersMiddleware
    def initialize(app)
      @app = app
    end

    def call(env)
      status, headers, body = @app.call(env)

      headers["Referrer-Policy"] ||= "strict-origin-when-cross-origin"
      headers["X-Content-Type-Options"] ||= "nosniff"
      headers["X-Frame-Options"] ||= "SAMEORIGIN"

      unless Edusentrix::Runtime.public_indexing?
        headers["X-Robots-Tag"] ||= "noindex, nofollow"
      end

      [ status, headers, body ]
    end
  end
end
