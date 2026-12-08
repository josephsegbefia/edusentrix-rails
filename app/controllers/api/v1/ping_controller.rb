# frozen_string_literal: true

module Api
  module V1
    # Unauthenticated API boundary smoke check — no tenant data.
    class PingController < BaseController
      def show
        render json: {
          api: "v1",
          status: "ok",
          request_id: Current.request_id || request.request_id
        }
      end
    end
  end
end
