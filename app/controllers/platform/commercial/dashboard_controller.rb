# frozen_string_literal: true

module Platform
  module Commercial
    class DashboardController < Platform::BaseController
      def show
        return unless authorize_platform!("platform.commercial.read")

        @metrics = ::Commercial::Reporting.new.metrics
        @products = ::Commercial::Product.order(:solution_key)
        @price_books = ::Commercial::PriceBook.order(created_at: :desc).limit(20)
        @subscriptions = ::Commercial::Subscription.order(created_at: :desc).limit(20)
        @publish_blocked_reason = "Publication requires approved privileged step-up and platform administrator provisioning."
      end
    end
  end
end
