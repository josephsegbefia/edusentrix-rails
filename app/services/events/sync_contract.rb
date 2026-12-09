# frozen_string_literal: true

module Events
  # Versioned synchronization contract for web realtime and future Konect/Learn clients.
  # Payloads stay minimal — clients re-fetch authorized resources after invalidation.
  module SyncContract
    CURRENT_SCHEMA_VERSION = 1

    CONTRACTS = {
      "platform.demo.ping" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: false,
        description: "Harmless development ping for outbox/realtime verification"
      },
      "platform.notification.created" => {
        schema_version: 1,
        channels: %w[user],
        resource_ref_required: true,
        description: "Persistent in-app notification available for authorized re-fetch"
      },
      "platform.task.progress" => {
        schema_version: 1,
        channels: %w[user],
        resource_ref_required: true,
        description: "Background task progress invalidation"
      },
      "platform.audit.recorded" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "Audit record created (metadata only)"
      },
      "platform.file.available" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "Institutional file metadata available for authorized download"
      },
      "institution.school.created" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "School created within an organisation"
      },
      "institution.school.updated" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "School profile or preferences updated"
      },
      "institution.campus.changed" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "Campus created or updated"
      },
      "institution.people.changed" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "Student, guardian or staff directory invalidation (ids only)"
      },
      "institution.academic.structure.changed" => {
        schema_version: 1,
        channels: %w[institution],
        resource_ref_required: true,
        description: "Academic year, period, class, subject or assignment invalidation"
      }
    }.freeze

    module_function

    def known?(event_type)
      CONTRACTS.key?(event_type)
    end

    def fetch(event_type)
      CONTRACTS.fetch(event_type) { raise ArgumentError, "unknown event type: #{event_type}" }
    end

    def schema_version_for(event_type)
      fetch(event_type)[:schema_version]
    end
  end
end
