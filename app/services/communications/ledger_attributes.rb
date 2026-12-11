# frozen_string_literal: true

module Communications
  # Extracts durable ledger columns from adapter metadata without retaining secrets.
  module LedgerAttributes
    SECRET_KEYS = %w[
      inspection_code
      inspection_token
      otp
      otp_code
      code
      api_key
      arkesel_api_key
      body
      message
    ].freeze

    LEDGER_KEYS = %w[
      organisation_id
      school_id
      category
      source_type
      source_id
      correlation_id
      idempotency_key
    ].freeze

    module_function

    def split(metadata)
      meta = metadata.to_h.deep_dup
      meta.stringify_keys!
      inspection_secret = meta.delete("inspection_code") || meta.delete("inspection_token")
      SECRET_KEYS.each { |key| meta.delete(key) }

      attrs = {
        organisation_id: meta.delete("organisation_id"),
        school_id: meta.delete("school_id"),
        category: meta.delete("category").presence || Categories::PLATFORM_ESSENTIAL,
        source_type: meta.delete("source_type"),
        source_id: meta.delete("source_id"),
        correlation_id: meta.delete("correlation_id"),
        idempotency_key: meta.delete("idempotency_key")
      }

      [ attrs, meta, inspection_secret ]
    end
  end
end
