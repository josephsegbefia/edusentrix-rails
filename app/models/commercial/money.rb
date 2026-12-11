# frozen_string_literal: true

module Commercial
  # Exact money using integer minor units. Never use Float for currency.
  class Money
    include Comparable

    attr_reader :amount_minor, :currency

    def self.from_major(amount, currency:)
      raise ArgumentError, "major amount must be Numeric" unless amount.is_a?(Numeric)
      raise ArgumentError, "floating-point majors are rejected" if amount.is_a?(Float)

      minor = (BigDecimal(amount.to_s) * 100).to_i
      new(minor, currency: currency)
    end

    def initialize(amount_minor, currency:)
      raise ArgumentError, "amount_minor must be Integer" unless amount_minor.is_a?(Integer)
      raise ArgumentError, "currency required" if currency.blank?

      @amount_minor = amount_minor
      @currency = currency.to_s.upcase
    end

    def +(other)
      assert_same_currency!(other)
      self.class.new(amount_minor + other.amount_minor, currency: currency)
    end

    def -(other)
      assert_same_currency!(other)
      self.class.new(amount_minor - other.amount_minor, currency: currency)
    end

    def *(factor)
      raise ArgumentError, "factor must be Numeric" unless factor.is_a?(Numeric)
      raise ArgumentError, "floating-point factors are rejected" if factor.is_a?(Float)

      scaled = (BigDecimal(amount_minor.to_s) * BigDecimal(factor.to_s)).round(0, BigDecimal::ROUND_HALF_EVEN).to_i
      self.class.new(scaled, currency: currency)
    end

    def zero?
      amount_minor.zero?
    end

    def <=>(other)
      assert_same_currency!(other)
      amount_minor <=> other.amount_minor
    end

    def format
      major = BigDecimal(amount_minor) / 100
      "#{currency} #{Kernel.format('%.2f', major)}"
    end

    def to_h
      { amount_minor: amount_minor, currency: currency }
    end

    private

    def assert_same_currency!(other)
      raise ArgumentError, "money operands must match currency" unless other.is_a?(self.class) && other.currency == currency
    end
  end
end
