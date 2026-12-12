# frozen_string_literal: true

require "test_helper"

class WorkspaceAuthorizationTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "Multi", phone: "+233244000001", phone_verified_at: Time.current)
    @m1 = create_membership!(user: @user, organisation: @graph[:org_a], scope_type: "school", school: @graph[:school_a1], roles: [ "school_owner" ])
    @m2 = create_membership!(user: @user, organisation: @graph[:org_b], scope_type: "school", school: @graph[:school_b1], roles: [ "teacher" ])
    issue = Auth::SessionManager.create_session!(user: @user, membership: @m1)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "unauthorized institutional switch is rejected" do
    foreign_user = create_user!(name: "Foreign", phone: "+233244000002", phone_verified_at: Time.current)
    foreign = create_membership!(user: foreign_user, organisation: @graph[:org_b], scope_type: "school", school: @graph[:school_b1], roles: [ "teacher" ])

    patch institutional_context_path, params: { membership_id: foreign.id }
    assert_redirected_to institutional_context_path
  end

  test "authorized switch updates context" do
    patch institutional_context_path, params: { membership_id: @m2.id }
    assert_redirected_to workspace_path
    follow_redirect!
    assert_match(/School B1/, response.body)
  end

  test "guardian-primary switch lands on family portal" do
    guardian = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a2],
      roles: [ "parent_guardian" ]
    )

    patch institutional_context_path, params: { membership_id: guardian.id }
    assert_redirected_to family_root_path
  end

  test "suspended membership cannot keep workspace access" do
    @m1.suspend!
    get workspace_path
    assert_response :redirect
  end
end
