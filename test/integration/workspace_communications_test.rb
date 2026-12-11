# frozen_string_literal: true

require "test_helper"

class WorkspaceCommunicationsTest < ActionDispatch::IntegrationTest
  setup do
    graph = build_org_graph!
    @organisation = graph[:org_a]
    @school = graph[:school_a1]
    @owner = create_user!(name: "Comms Owner", phone: "+233241009901", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @organisation,
      scope_type: "school",
      school: @school,
      roles: [ "school_owner" ]
    )
    issue = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    CommunicationDelivery.create!(
      channel: "sms",
      destination: "+233241009999",
      template_key: "invitation.issued",
      status: "simulated",
      category: Communications::Categories::PLATFORM_ESSENTIAL,
      operation_key: "auth.invitation.issue",
      source_solution: "core",
      organisation: @organisation,
      school: @school,
      provider: "test",
      metadata: { "note" => "recorded_not_external_success" }
    )
  end

  test "authorized owner can view communications history without fabricated success rate" do
    get workspace_communications_path
    assert_response :success
    assert_includes response.body, "Communications"
    assert_includes response.body, "No external provider evidence yet"
    assert_includes response.body, "Recorded only"
    assert_includes response.body, "****"
    refute_includes response.body, "+233241009999"
  end

  test "unauthorized membership cannot read communications" do
    teacher = create_user!(name: "Teacher", phone: "+233241009902", phone_verified_at: Time.current)
    membership = create_membership!(
      user: teacher,
      organisation: @organisation,
      scope_type: "school",
      school: @school,
      roles: [ "teacher" ]
    )
    issue = Auth::SessionManager.create_session!(user: teacher, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token

    get workspace_communications_path
    assert_response :redirect
  end
end
