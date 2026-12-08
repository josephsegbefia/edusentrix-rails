# frozen_string_literal: true

require "zlib"

module Events
  # Persists domain outbox rows inside the caller's open transaction (P-RT-001).
  # Rolled-back transactions never leave deliverable events.
  class OutboxPublisher
    def publish!(
      event_type:,
      organisation: nil,
      school: nil,
      campus: nil,
      actor: nil,
      resource: nil,
      correlation_id: nil,
      payload: {},
      occurred_at: Time.current
    )
      raise ArgumentError, "unknown event type: #{event_type}" unless SyncContract.known?(event_type)
      raise ArgumentError, "payload must be a Hash" unless payload.is_a?(Hash)

      safe_payload = sanitize_payload(payload)
      event_id = SecureRandom.uuid
      schema_version = SyncContract.schema_version_for(event_type)

      stream_seq = next_stream_seq(school)

      OutboxEvent.create!(
        event_id: event_id,
        event_type: event_type,
        schema_version: schema_version,
        organisation_id: organisation&.id,
        school_id: school&.id,
        campus_id: campus&.id,
        actor_id: actor&.id,
        resource_type: resource&.class&.name,
        resource_id: resource&.id,
        correlation_id: correlation_id.presence || Current.request_id,
        payload: safe_payload,
        stream_seq: stream_seq,
        delivery_status: "pending",
        occurred_at: occurred_at,
        available_at: Time.current
      )
    end

    private

    SENSITIVE_KEYS = %w[
      password password_digest otp otp_code token secret access_token refresh_token
      authorization authorization_header session_token
    ].freeze

    def sanitize_payload(payload)
      payload.deep_stringify_keys.each_with_object({}) do |(key, value), clean|
        next if SENSITIVE_KEYS.include?(key.to_s.downcase)

        clean[key] = value.is_a?(Hash) ? sanitize_payload(value) : value
      end
    end

    def next_stream_seq(school)
      return nil if school.blank?

      # Transaction-scoped advisory lock prevents concurrent duplicate stream_seq.
      lock_key = Zlib.crc32("outbox-school-#{school.id}")
      OutboxEvent.connection.execute(
        OutboxEvent.sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?)", lock_key ])
      )
      OutboxEvent.where(school_id: school.id).maximum(:stream_seq).to_i + 1
    end
  end
end

