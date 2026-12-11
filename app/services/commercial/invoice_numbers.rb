# frozen_string_literal: true

require "zlib"

module Commercial
  module InvoiceNumbers
    module_function

    # Concurrency-safe via advisory lock + unique constraint on invoice_number.
    def next!
      ApplicationRecord.transaction do
        ApplicationRecord.connection.exec_query(
          "SELECT pg_advisory_xact_lock($1)",
          "commercial_invoice_numbers_lock",
          [ ActiveRecord::Relation::QueryAttribute.new("key", lock_key, ActiveRecord::Type::BigInteger.new) ]
        )
        stamp = Time.current.strftime("%Y%m%d")
        prefix = "ES-SUB-#{stamp}-"
        last = Invoice.where("invoice_number LIKE ?", "#{prefix}%").order(:invoice_number).lock.max_by(&:invoice_number)
        seq = last ? last.invoice_number.split("-").last.to_i + 1 : 1
        format("%s%05d", prefix, seq)
      end
    end

    def lock_key
      Zlib.crc32("commercial_invoice_numbers") & 0x7fffffffffffffff
    end
  end
end
