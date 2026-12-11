# frozen_string_literal: true

module Commercial
  # Server-authoritative quotation. Client totals are never trusted.
  class Quotation
    Error = Class.new(StandardError)
    Unavailable = Class.new(Error)
    Ambiguous = Class.new(Error)

    Result = Data.define(:quote)

    DEFAULT_TTL = 30.minutes

    def initialize(actor:, organisation:, school: nil)
      @actor = actor
      @organisation = organisation
      @school = school
    end

    def call(solution_keys:, billing_interval:, size_basis:, size_value:, interval_count: 1, bundle_code: nil, idempotency_key: nil)
      keys = Array(solution_keys).map(&:to_s).uniq
      raise Unavailable, "no products selected" if keys.empty?

      if bundle_code.present?
        bundle = Bundle.published.find_by(code: bundle_code)
        raise Unavailable, "bundle unavailable" unless bundle

        keys = bundle.keys
      end

      keys.each do |key|
        state = ProductCatalogue.state_for(key)
        raise Unavailable, "#{key} is not purchasable" unless state.purchasable
      end

      account = BillingAccounts.ensure!(organisation: @organisation, school: @school)
      book = resolve_price_book!(account)
      band, billable = resolve_size!(size_basis: size_basis, size_value: size_value)
      raise Unavailable, "custom quotation required for this school size" if band == "custom_quote"

      lines = build_lines!(keys: keys, book: book, band: band, billing_interval: billing_interval, interval_count: interval_count)
      apply_bundle_pricing!(lines, bundle_code, book.currency) if bundle_code.present?
      prevent_double_charge!(keys)

      subtotal = lines.sum { |line| line.fetch("amount_minor").to_i }
      discount = lines.sum { |line| line.fetch("discount_minor", 0).to_i }
      tax = 0 # tax rates OPEN — never invent
      total = subtotal - discount + tax

      quote = Quote.create!(
        billing_account: account,
        organisation: @organisation,
        school: @school,
        actor: @actor,
        price_book: book,
        currency: book.currency,
        size_basis: size_basis.to_s,
        size_band: band,
        declared_size: (size_basis.to_s == "declared" ? size_value.to_i : nil),
        measured_size: (size_basis.to_s == "measured" ? size_value.to_i : SizeBand.measured_active_students(@school)),
        billable_size: billable,
        billing_interval: billing_interval.to_s,
        interval_count: interval_count,
        line_items: lines,
        subtotal_minor: subtotal,
        discount_minor: discount,
        tax_minor: tax,
        total_minor: total,
        status: "open",
        expires_at: Time.current + DEFAULT_TTL,
        idempotency_key: idempotency_key
      )

      Result.new(quote)
    rescue ActiveRecord::RecordNotUnique
      existing = Quote.find_by!(idempotency_key: idempotency_key)
      Result.new(existing)
    end

    private

    def resolve_price_book!(account)
      books = PriceBook.published.where(market_code: account.market_code, currency: account.currency).select { |book| book.covers? }
      raise Ambiguous, "multiple published price books apply" if books.size > 1
      raise Unavailable, "no published price book for market #{account.market_code}" if books.empty?

      books.first
    end

    def resolve_size!(size_basis:, size_value:)
      case size_basis.to_s
      when "declared"
        raise Unavailable, "declared size required" if size_value.blank?

        value = Integer(size_value)
        [ SizeBand.for_count(value), value ]
      when "measured"
        value = SizeBand.measured_active_students(@school)
        raise Unavailable, "no measured students; declare institutional size" if value <= 0 && @school.present?

        value = Integer(size_value) if size_value.present? && value <= 0
        [ SizeBand.for_count(value), value ]
      when "approved_contractual"
        raise Unavailable, "contractual size required" if size_value.blank?

        value = Integer(size_value)
        [ SizeBand.for_count(value), value ]
      else
        raise Unavailable, "unknown size basis"
      end
    end

    def build_lines!(keys:, book:, band:, billing_interval:, interval_count:)
      keys.map do |key|
        price = book.prices.find_by!(
          solution_key: key,
          size_band: band,
          billing_interval: billing_interval.to_s,
          interval_count: interval_count
        )
        {
          "solution_key" => key,
          "amount_minor" => price.unit_amount_minor,
          "discount_minor" => 0,
          "quantity" => 1,
          "price_snapshot" => price.snapshot,
          "label" => Solutions::Catalogue.fetch(key).name
        }
      end
    end

    def apply_bundle_pricing!(lines, bundle_code, currency)
      bundle = Bundle.published.find_by!(code: bundle_code)
      case bundle.pricing_mode
      when "fixed"
        raise Unavailable, "bundle currency mismatch" if bundle.currency != currency
        raise Unavailable, "bundle fixed price missing" if bundle.fixed_amount_minor.blank?

        # Replace line amounts with proportional allocation of fixed total to keep line transparency.
        original = lines.sum { |line| line["amount_minor"] }
        raise Unavailable, "bundle overlap unresolved — empty lines" if original.zero?

        allocated = 0
        lines.each_with_index do |line, index|
          if index == lines.size - 1
            line["amount_minor"] = bundle.fixed_amount_minor - allocated
          else
            share = (BigDecimal(line["amount_minor"]) * BigDecimal(bundle.fixed_amount_minor) / BigDecimal(original)).round(0, BigDecimal::ROUND_HALF_EVEN).to_i
            line["amount_minor"] = share
            allocated += share
          end
          line["bundle_code"] = bundle.code
        end
      when "percent"
        raise Unavailable, "percent discount unapproved" if bundle.percent_discount.blank?

        # Percent stacking OPEN — apply only when explicitly published; still block ambiguous stacks elsewhere.
        lines.each do |line|
          off = (BigDecimal(line["amount_minor"]) * BigDecimal(bundle.percent_discount) / 100).round(0, BigDecimal::ROUND_HALF_EVEN).to_i
          line["discount_minor"] = off
          line["amount_minor"] = line["amount_minor"] # gross; discount tracked separately
          line["bundle_code"] = bundle.code
        end
      else
        raise Unavailable, "unsupported bundle pricing"
      end
    end

    def prevent_double_charge!(keys)
      active = Subscription.commercially_active.where(organisation_id: @organisation.id)
      active = active.where(school_id: [ nil, @school.id ]) if @school
      covered = active.flat_map(&:solution_keys)
      overlap = keys & covered
      return if overlap.empty?

      raise Ambiguous, "products already subscribed (#{overlap.join(', ')}); overlap policy requires review"
    end
  end
end
