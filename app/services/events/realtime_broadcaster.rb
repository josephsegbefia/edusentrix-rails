# frozen_string_literal: true

module Events
  # Minimal payload broadcast. Recipients re-fetch authorized resources.
  class RealtimeBroadcaster
    def envelope_for(event)
      envelope = {
        event_id: event.event_id,
        event_type: event.event_type,
        schema_version: event.schema_version,
        organisation_id: event.organisation_id,
        school_id: event.school_id,
        resource_type: event.resource_type,
        resource_id: event.resource_id,
        correlation_id: event.correlation_id,
        stream_seq: event.stream_seq,
        occurred_at: event.occurred_at.iso8601(3)
      }
      envelope[:campus_id] = event.campus_id if event.respond_to?(:campus_id) && event.campus_id.present?
      envelope
    end

    def broadcast(event)
      envelope = envelope_for(event)

      if event.school_id.present?
        ActionCable.server.broadcast(
          InstitutionStreamChannel.stream_name(event.school_id),
          envelope
        )
      end

      if event.event_type == "platform.notification.created" && event.payload["recipient_id"].present?
        ActionCable.server.broadcast(
          UserNotificationsChannel.stream_name(event.payload["recipient_id"]),
          envelope
        )
      end

      envelope
    end
  end
end
