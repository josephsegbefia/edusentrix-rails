# frozen_string_literal: true

# Server-side mirror of es/date_utils civil YYYY-MM-DD contract (strict full-year format).
module CivilDate
  ISO_DATE_RE = /\A(\d{4})-(\d{2})-(\d{2})\z/

  module_function

  def parse(str)
    m = str.to_s.strip.match(ISO_DATE_RE)
    raise ArgumentError, "invalid civil date" unless m

    Date.new(m[1].to_i, m[2].to_i, m[3].to_i)
  rescue Date::Error
    raise ArgumentError, "invalid civil date"
  end
end