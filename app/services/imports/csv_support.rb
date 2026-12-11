# frozen_string_literal: true

require "digest"

module Imports
  module CsvSupport
    MAX_BYTES = 5.megabytes
    MAX_ROWS = 5_000

    module_function

    def digest_io(io)
      data = io.respond_to?(:read) ? io.read : io.to_s
      io.rewind if io.respond_to?(:rewind)
      Digest::SHA256.hexdigest(data)
    end

    def read_table(io)
      raw = io.respond_to?(:read) ? io.read : io.to_s
      io.rewind if io.respond_to?(:rewind)

      raise People::StudentCsvImporter::Error, "CSV file is empty" if raw.blank?
      raise People::StudentCsvImporter::Error, "CSV file exceeds #{MAX_BYTES / 1.megabyte}MB limit" if raw.bytesize > MAX_BYTES

      table = CSV.parse(raw, headers: true, header_converters: :symbol)
      raise People::StudentCsvImporter::Error, "CSV has no rows" if table.blank?
      raise People::StudentCsvImporter::Error, "CSV exceeds #{MAX_ROWS} row limit" if table.size > MAX_ROWS

      duplicate_headers = table.headers.compact.group_by(&:itself).select { |_header, rows| rows.size > 1 }.keys
      if duplicate_headers.any?
        raise People::StudentCsvImporter::Error, "Duplicate column headers: #{duplicate_headers.join(', ')}"
      end

      table
    end

    def mapping_for(table)
      { "headers" => table.headers.compact.map(&:to_s) }
    end

    def unsupported_headers(table, allowed:)
      allowed_syms = allowed.map(&:to_sym)
      table.headers.compact.map(&:to_sym).uniq - allowed_syms
    end

    def duplicate_keys_within_file(rows, key)
      seen = {}
      duplicates = []
      rows.each_with_index do |row, index|
        value = row[key].to_s.strip.presence
        next if value.blank?

        line = index + 2
        if seen.key?(value)
          duplicates << { line: line, value: value, first_line: seen[value] }
        else
          seen[value] = line
        end
      end
      duplicates
    end
  end
end