# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::API
      before_action :set_request_id_header

      rescue_from Authorization::UnknownPermission do |error|
        render_api_error(code: "unknown_permission", message: error.message, status: :forbidden)
      end

      rescue_from Authorization::Denied, Authorization::ContextError do |error|
        render_api_error(code: "forbidden", message: error.message, status: :forbidden)
      end

      rescue_from ActiveRecord::RecordNotFound do
        render_api_error(code: "not_found", message: "Resource not found", status: :not_found)
      end

      private

      def set_request_id_header
        response.set_header("X-Request-Id", Current.request_id || request.request_id)
      end

      def render_api_error(code:, message:, status:)
        render json: {
          error: {
            code: code,
            message: message,
            request_id: Current.request_id || request.request_id
          }
        }, status: status
      end

      # Placeholder — real authentication arrives in ED2-03.
      def require_api_actor!
        render_api_error(code: "unauthorized", message: "Authentication required", status: :unauthorized)
      end
    end
  end
end
