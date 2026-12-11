# frozen_string_literal: true

require "test_helper"

class WorkspaceRealtimeSyncTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Realtime Owner", phone: "+233241000964", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    session = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end

  test "workspace layout mounts institution sync and action cable consumer" do
    get workspace_path
    assert_response :success
    assert_select "meta[name='action-cable-url']"
    assert_select "body[data-controller*='institution-sync'][data-institution-sync-school-id-value=?]", @graph[:school_a1].id.to_s
    assert_select "[data-institution-sync-target='banner']", text: /Newer information is available/
  end

  test "outbox dispatch delivers institution stream envelope" do
    Current.establish!(
      actor: @owner,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1]
    )
    event = Events::OutboxPublisher.new.publish!(
      event_type: "institution.people.changed",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      campus: @graph[:campus_a1_main],
      actor: @owner
    )
    Events::Dispatcher.new.dispatch_batch!

    messages = ActionCable.server.pubsub.broadcasts(
      InstitutionStreamChannel.stream_name(@graph[:school_a1].id)
    )
    assert messages.any?
    body = messages.last
    body = JSON.parse(body) if body.is_a?(String)
    payload = body.with_indifferent_access
    assert_equal event.event_id, payload[:event_id]
    assert_equal @graph[:campus_a1_main].id, payload[:campus_id]
    assert event.reload.delivered?
  end
end