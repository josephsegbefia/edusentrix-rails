# frozen_string_literal: true

module Finance
  module Money
    MAX_MINOR = 9_223_372_036_854_775_807

    def self.parse(text, precision:)
      value = text.to_s.strip
      match = /\A([0-9]{1,19})(?:\.([0-9]+))?\z/.match(value)
      if !match || match[2].to_s.length > precision
        raise ArgumentError, "Enter an exact amount with up to #{precision} decimal places."
      end

      minor = match[1].to_i * (10**precision) + match[2].to_s.ljust(precision, "0").to_i
      raise ArgumentError, "Amount is outside the supported range." unless minor.between?(1, MAX_MINOR)

      minor
    end

    def self.format(minor, currency:, precision:)
      major, fraction = minor.abs.divmod(10**precision)
      grouped = major.to_s.reverse.scan(/.{1,3}/).join(",").reverse
      decimals = precision.positive? ? ".#{fraction.to_s.rjust(precision, '0')}" : ""
      "#{currency} #{'-' if minor.negative?}#{grouped}#{decimals}"
    end
  end
end
