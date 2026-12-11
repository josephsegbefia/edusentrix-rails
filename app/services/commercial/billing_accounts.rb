# frozen_string_literal: true

module Commercial
  module BillingAccounts
    module_function

    def ensure!(organisation:, school: nil, market_code: nil, currency: nil)
      market = market_code.presence || school&.country_code || organisation.country_code || "GH"
      curr = currency.presence || default_currency_for(market)

      BillingAccount.find_or_create_by!(organisation_id: organisation.id, school_id: school&.id) do |account|
        account.market_code = market
        account.currency = curr
        account.status = "active"
      end
    end

    def default_currency_for(market_code)
      case market_code.to_s.upcase
      when "GH" then "GHS"
      when "NG" then "NGN"
      else "USD"
      end
    end
  end
end
