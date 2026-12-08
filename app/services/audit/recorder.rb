# frozen_string_literal: true

module Audit
  # Canonical durable audit writer. Ordinary users cannot update/delete rows.
  #
  # Distinctions:
  # - Business audit history → AuditEvent (this)
  # - Operational logs → Rails.logger
  # - Rejected security attempts → AuditEvent with outcome: rejected (no secrets)
  class Recorder
    SENSITIVE_KEYS = %w[
      password password_digest otp otp_code token secret access_token refresh_token
      authorization session_token credentials
    ].freeze

    def record!(
      action:,
      resource:,
      outcome: "success",
      actor: Current.actor,
      organisation: Current.organisation,
      school: Current.school,
      campus: Current.campus,
      metadata: {},
      correlation_id: Current.request_id,
      request_id: Current.request_id,
      occurred_at: Time.current
    )
      AuditEvent.create!(
        actor_id: actor&.id,
        organisation_id: organisation&.id || resource.try(:organisation_id),
        school_id: school&.id || resource.try(:school_id),
        campus_id: campus&.id || resource.try(:campus_id),
        action: action,
        resource_type: resource.is_a?(Class) ? resource.name : resource.class.name,
        resource_id: resource.try(:id),
        correlation_id: correlation_id,
        request_id: request_id,
        outcome: outcome,
        metadata: sanitize(metadata),
        occurred_at: occurred_at
      )
    end

    private

    def sanitize(metadata)
      metadata.deep_stringify_keys.each_with_object({}) do |(key, value), clean|
        next if SENSITIVE_KEYS.include?(key.to_s.downcase)

        clean[key] = value.is_a?(Hash) ? sanitize(value) : value
      end
    end
  end
end
