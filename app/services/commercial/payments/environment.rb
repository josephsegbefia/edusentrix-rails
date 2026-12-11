# frozen_string_literal: true

module Commercial
  module Payments
    module Environment
      module_function

      def current
        configured = ENV["COMMERCIAL_PAYMENT_ENVIRONMENT"].presence
        return configured if configured.in?(%w[test live recorded])
        return "test" if Rails.env.test?
        return "recorded" if Rails.env.development?

        "test"
      end

      def live_payments_enabled?
        # Explicit owner opt-in. Even when set, only payments with environment "live"
        # may activate; recorded/test payments are rejected while this flag is on.
        ActiveModel::Type::Boolean.new.cast(ENV["COMMERCIAL_LIVE_PAYMENTS"]) == true
      end

      def allow_activation_for?(payment)
        return false if live_payments_enabled? && !payment.live?
        return false if payment.live? && !live_payments_enabled?

        true
      end
    end
  end
end
