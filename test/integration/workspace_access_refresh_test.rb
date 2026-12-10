# frozen_string_literal: true

require "test_helper"

class WorkspaceAccessRefreshTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @school, @organisation = @graph.values_at(:school_a1, :org_a)
    @owner = create_user!(name: "Access Owner", phone: "+233200099831", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @organisation, school: @school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
    @previous_adapter = ENV["COMMUNICATIONS_SMS_ADAPTER"]
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway.reset_adapter!
  end

  teardown do
    @previous_adapter ? ENV["COMMUNICATIONS_SMS_ADAPTER"] = @previous_adapter : ENV.delete("COMMUNICATIONS_SMS_ADAPTER")
    Communications::SmsGateway.reset_adapter!
  end

  test "school invite accepts school scope and records a simulated delivery" do
    assert_difference "Invitation.count", 1 do
      assert_difference "CommunicationDelivery.count", 1 do
        post workspace_invitations_path, params: { modal: "1", phone: "+233200099832", role_key: "teacher" }
      end
    end
    assert_response :success
    assert_select "main h1", "Invitation prepared"
    invitation = Invitation.order(:created_at).last
    assert_nil invitation.campus_id
    assert_equal @school.id, invitation.school_id
    assert_equal "simulated", CommunicationDelivery.order(:created_at).last.status
    assert_no_match(/\+233200099832/, response.body)
  end

  test "invalid invitation reopens the shared modal with the selected role" do
    assert_no_difference "Invitation.count" do
      post workspace_invitations_path, params: { modal: "1", phone: "invalid", role_key: "bursar" }
    end
    assert_response :unprocessable_entity
    assert_select "#invite-teammate-dialog:not([hidden])"
    assert_select ".es-form-errors", text: /valid mobile number/
    assert_select 'select[name="role_key"] option[value="bursar"][selected]'
  end

  test "invitation directory treats overdue pending rows as expired and clamps pages" do
    pending = invitation!(expires_at: 2.days.from_now)
    overdue = invitation!(expires_at: 1.day.ago)
    other = invitation!(school: @graph[:school_a2], expires_at: 2.days.from_now)
    get workspace_invitations_path(tab: "expired", page: 999)
    assert_response :success
    assert_select ".es-invitation-card", count: 1
    assert_select '.es-invitation-card[data-invitation-status="expired"]'
    assert_select "form[action=?]", resend_workspace_invitation_path(overdue), count: 0
    directory = Invitations::Directory.new(scope: Invitation.where(school: @school), params: { tab: "pending", page: 999 })
    assert_equal [ pending.id ], directory.rows.map(&:id)
    assert_equal 1, directory.page
    refute_includes directory.rows.map(&:id), other.id
  end

  test "invitation search matches readable roles and status tabs retain search" do
    invitation!(role_key: "school_administrator")
    invitation!(role_key: "teacher")
    get workspace_invitations_path(q: "administrator")
    assert_response :success
    assert_select ".es-invitation-card", count: 1
    assert_select 'a[href*="tab=pending"][href*="q=administrator"]'
  end

  test "revoke is scoped and overdue reminders cannot send" do
    overdue = invitation!(expires_at: 1.day.ago)
    assert_no_difference "CommunicationDelivery.count" do
      post resend_workspace_invitation_path(overdue)
    end
    assert_redirected_to workspace_invitations_path
    pending = invitation!
    post revoke_workspace_invitation_path(pending)
    assert_equal "revoked", pending.reload.status
    outside = invitation!(school: @graph[:school_a2])
    post revoke_workspace_invitation_path(outside)
    assert_equal "pending", outside.reload.status
  end

  test "saving interest only updates school preferences" do
    assert_no_difference "SolutionEntitlement.count" do
      post toggle_interest_workspace_solution_path("finance")
    end
    assert_includes @school.reload.solution_interests, "finance"
    assert_empty @graph[:school_a2].reload.solution_interests
    get workspace_solution_path("finance")
    assert_response :success
    assert_select "main h1", "Finance"
    assert_match(/does not create a subscription or entitlement/, response.body)
  end

  test "team pagination clamps to existing members and detail renders permission names" do
    directory = People::TeamDirectory.new(scope: Membership.where(id: @membership.id), organisation: @organisation, school: @school, params: { page: 999 })
    assert_equal 1, directory.page
    assert_equal [ @membership.id ], directory.rows.map { |row| row.membership.id }
    get member_workspace_team_path(@membership)
    assert_response :success
    assert_select ".es-permission-list strong", text: "Manage academic structure"
  end

  private

  def invitation!(school: @school, role_key: "teacher", expires_at: 7.days.from_now)
    Invitation.create!(organisation: @organisation, school: school, scope_type: "school", invited_by: @owner, destination_e164: "+233200099833", role_key: role_key, token_digest: SecureRandom.hex(32), status: "pending", expires_at: expires_at)
  end
end
