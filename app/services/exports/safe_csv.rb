# frozen_string_literal: true

require "csv"

module Exports
  # Neutralizes spreadsheet formula injection for user-controlled cell values.
  module SafeCsv
    INJECTION_PATTERN = /\A[=+\-@\t\r]/

    module_function

    def cell(value)
      return "" if value.nil?

      str = value.to_s
      return str unless str.match?(INJECTION_PATTERN)

      "'#{str}"
    end

    def row(values)
      values.map { |value| cell(value) }
    end

    def generate
      CSV.generate(headers: true) do |csv|
        yield csv
      end
    end
  end
end