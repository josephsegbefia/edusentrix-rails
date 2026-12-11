# frozen_string_literal: true

require "test_helper"

module Events
  class RealtimeBroadcasterTest < ActiveSupport::TestCase
    test "envelope carries campus scope when present on outbox event" do
      graph = build_org_graph!
      event = OutboxEvent.new(
        event_id: SecureRandom.uuid,
        event_type: "institution.people.changed",
        schema_version: 1,
        organisation_id: graph[:org_a].id,
        school_id: graph[:school_a1].id,
        campus_id: graph[:campus_a1_main].id,
        occurred_at: Time.current,
        delivery_status: "delivered",
        stream_seq: 12
      )

      envelope = RealtimeBroadcaster.new.envelope_for(event)

      assert_equal graph[:campus_a1_main].id, envelope[:campus_id]
      assert_equal 12, envelope[:stream_seq]
    end
  end
end