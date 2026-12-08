# frozen_string_literal: true

module Edusentrix
  class RequestContextMiddleware
    def initialize(app)
      @app = app
    end

    def call(env)
      request_id = env["HTTP_X_REQUEST_ID"].presence || SecureRandom.uuid
      Current.request_id = request_id
      env["edusentrix.request_id"] = request_id

      status, headers, body = @app.call(env)
      headers["X-Request-Id"] = request_id
      [ status, headers, body ]
    ensure
      Current.reset
    end
  end
end
