# frozen_string_literal: true

module Finance
  module Configuration
    Profile = Data.define(:version, :currency, :precision, :locale, :rounding, :tax_treatment)
    PROFILES = {
      "GH" => Profile.new("GH-1", "GHS", 2, "en-GH", :reject_excess_precision, :unconfigured)
    }.freeze

    PROPOSED_ACCOUNTS = [
      ["1000", "Cash and bank", "asset", "general"],
      ["1100", "Student receivables", "asset", "control"],
      ["1200", "Payment clearing", "asset", "clearing"],
      ["2000", "Supplier payables", "liability", "control"],
      ["2100", "Customer advances", "liability", "control"],
      ["3000", "Opening fund balance", "equity", "general"],
      ["4000", "Tuition income", "income", "general"],
      ["5000", "Education operating expenses", "expense", "general"]
    ].freeze

    def self.fetch(country)
      PROFILES.fetch(country) { raise ArgumentError, "This jurisdiction has no reviewed foundation configuration." }
    end
  end
end
