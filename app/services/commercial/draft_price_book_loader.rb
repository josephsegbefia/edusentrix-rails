# frozen_string_literal: true

module Commercial
  # Loads proposed Ghana draft prices as *draft* records only when explicitly invoked.
  # Never publishes. Never runs automatically against the owner-managed development DB.
  class DraftPriceBookLoader
    PATH = Rails.root.join("config/commercial/ghana_draft_price_book.yml")

    def self.load_ghana_draft!(force: false)
      new.load_ghana_draft!(force: force)
    end

    def load_ghana_draft!(force: false)
      data = YAML.safe_load_file(PATH).deep_symbolize_keys
      book = PriceBook.find_or_initialize_by(code: data.fetch(:code), version: 1)
      return book if book.persisted? && book.published? && !force

      book.assign_attributes(
        name: data.fetch(:name),
        market_code: data.fetch(:market_code),
        currency: data.fetch(:currency),
        status: "draft",
        notes: data[:notes]
      )
      book.save!

      data.fetch(:termly_prices_ghs_up_to_200).each do |solution_key, major|
        upsert_price!(book, solution_key, "up_to_200", "term", 1, Integer(major) * 100)
        # Derived larger bands via proposed multipliers — still draft.
        {
          "from_201_to_500" => BigDecimal("1.6"),
          "from_501_to_1000" => BigDecimal("2.5")
        }.each do |band, multiplier|
          amount = (BigDecimal(major) * 100 * multiplier).round(0, BigDecimal::ROUND_HALF_EVEN).to_i
          upsert_price!(book, solution_key, band, "term", 1, amount)
        end
      end

      learn = data.fetch(:learn)
      upsert_price!(book, "learn", "up_to_200", "month", 1, Integer(learn.fetch(:amount_ghs)) * 100, model: "per_learner")

      data.fetch(:bundles).each do |code, bundle|
        record = Bundle.find_or_initialize_by(code: code.to_s)
        record.assign_attributes(
          name: bundle.fetch(:name),
          status: "draft",
          market_code: data.fetch(:market_code),
          pricing_mode: bundle.key?(:fixed_ghs) ? "fixed" : "fixed",
          fixed_amount_minor: bundle[:fixed_ghs] ? Integer(bundle[:fixed_ghs]) * 100 : nil,
          currency: data.fetch(:currency),
          solution_keys: bundle.fetch(:solutions)
        )
        record.save!
      end

      book
    end

    private

    def upsert_price!(book, solution_key, size_band, interval, count, amount_minor, model: "flat")
      price = book.prices.find_or_initialize_by(
        solution_key: solution_key.to_s,
        size_band: size_band,
        billing_interval: interval,
        interval_count: count
      )
      price.unit_amount_minor = amount_minor
      price.pricing_model = model
      price.save!
    end
  end
end
