# frozen_string_literal: true

# Ruby-side currency exponent contract — mirrors es/money.js fraction digit rules for known ISO codes.
module MoneyContract
  FRACTION_DIGITS_BY_CURRENCY = {
    "GHS" => 2,
    "JPY" => 0,
    "KWD" => 3
  }.freeze

  DEFAULT_FRACTION_DIGITS = 2

  module_function

  def fraction_digits(currency)
    code = currency.to_s.strip.upcase
    return DEFAULT_FRACTION_DIGITS if code.empty?

    FRACTION_DIGITS_BY_CURRENCY.fetch(code, DEFAULT_FRACTION_DIGITS)
  end
end