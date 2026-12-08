# frozen_string_literal: true

require "test_helper"

class InstitutionStreamChannelTest < ActionCable::Channel::TestCase
  setup do
    @graph = build_org_graph!
    @user_a = create_user!(name: "Cable A", email: "cable-a@example.test")
    @user_b = create_user!(name: "Cable B", email: "cable-b@example.test")
    @membership_a = create_membership!(
      user: @user_a,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_administrator]
    )
    @membership_b = create_membership!(
      user: @user_b,
      organisation: @graph[:org_b],
      scope_type: "school",
      school: @graph[:school_b1],
      roles: %w[school_administrator]
    )
  end

  test "unauthorized subscription is rejected" do
    stub_connection current_user: @user_a, current_membership: nil
    subscribe school_id: @graph[:school_a1].id
    assert subscription.rejected?
  end

  test "cross-tenant school subscription is rejected" do
    stub_connection current_user: @user_a, current_membership: @membership_a
    subscribe school_id: @graph[:school_b1].id
    assert subscription.rejected?
  end

  test "authorized school subscription is confirmed" do
    stub_connection current_user: @user_a, current_membership: @membership_a
    subscribe school_id: @graph[:school_a1].id
    assert subscription.confirmed?
    assert_has_stream InstitutionStreamChannel.stream_name(@graph[:school_a1].id)
  end

  test "stale revoked membership rejects subscription" do
    @membership_a.update!(status: "revoked")
    stub_connection current_user: @user_a, current_membership: @membership_a
    subscribe school_id: @graph[:school_a1].id
    assert subscription.rejected?
  end


  test "reconcile returns delivered events after cursor" do
    Current.establish!(
      actor: @user_a,
      membership: @membership_a,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    first = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user_a
    )
    second = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user_a
    )
    Events::Dispatcher.new.dispatch_batch!

    stub_connection current_user: @user_a, current_membership: @membership_a
    subscribe school_id: @graph[:school_a1].id
    perform :reconcile, after_seq: first.stream_seq

    assert transmissions.any?
    payload = transmissions.last
    assert_equal "reconcile", payload["type"]
    event_ids = payload["events"].map { |e| e["event_id"] || e[:event_id] }

    assert_includes event_ids, second.event_id
    assert_not_includes event_ids, first.event_id
  end
end
