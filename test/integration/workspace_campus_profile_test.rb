# frozen_string_literal: true

require "test_helper"

class WorkspaceCampusProfileTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @campus = @graph[:campus_a1_main]
    @owner = create_user!(name: "Campus Owner", phone: "+233200099871", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    sign_in!(@owner, @membership)
  end

  test "campus profile shares hero details and form dialog without invented metrics" do
    get workspace_campus_path(@campus)
    assert_response :success
    assert_select "main h1", @campus.display_name
    assert_select ".es-details-card--profile", count: 2
    assert_select "#edit-campus-dialog.es-dialog"
    assert_select ".es-metric-card", count: 0
    assert_match(/Address not added/, response.body)
    assert_match(/Email not added/, response.body)
  end

  test "invalid modal edit preserves draft fields and leaves the profile unchanged" do
    patch workspace_campus_path(@campus), params: { modal: "1", campus: { display_name: "", location_label: "Draft location" } }
    assert_response :unprocessable_entity
    assert_select "main h1", "A1 Main"
    assert_select "#edit-campus-dialog:not([hidden])"
    assert_select ".es-form-errors", text: /Display name/
    assert_select 'input[name="campus[location_label]"][value="Draft location"]'
    assert_equal "A1 Main", @campus.reload.display_name
    assert_nil @campus.location_label
  end

  test "modal edit saves through campus manager without changing school or status" do
    patch workspace_campus_path(@campus), params: { modal: "1", campus: { display_name: "Ridge Campus", location_label: "Accra", address_line: "14 Ridge Road", contact_email: "ridge@example.test", contact_phone_e164: "+233200099872", school_id: @graph[:school_a2].id, status: "archived" } }
    assert_redirected_to workspace_campus_path(@campus)
    @campus.reload
    assert_equal "Ridge Campus", @campus.display_name
    assert_equal @graph[:school_a1].id, @campus.school_id
    assert_equal "active", @campus.status
    assert_equal "+233200099872", @campus.contact_phone_e164
    assert AuditEvent.exists?(resource_id: @campus.id, action: "campuses.update")
  end

  test "legacy contact number is preserved when it cannot be normalized" do
    @campus.update!(contact_phone_e164: "Reception extension 4")
    get edit_workspace_campus_path(@campus)
    assert_response :success
    assert_select 'input[name="campus[contact_phone_e164]"][value="Reception extension 4"]'
    assert_select ".es-phone", count: 0
  end

  test "standalone new and edit forms retain their contracts" do
    get new_workspace_campus_path
    assert_response :success
    assert_select "main h1", "Add campus"
    assert_select 'form[action=?] input[name="campus[school_id]"]', workspace_campuses_path
    patch workspace_campus_path(@campus), params: { campus: { display_name: "" } }
    assert_response :unprocessable_entity
    assert_select "main h1", "Edit campus"
    assert_select ".es-form-errors", text: /Display name/
  end

  test "profile and edit reject sibling and cross organisation campuses" do
    [ @graph[:campus_a2_main], Campus.create!(school: @graph[:school_b1], display_name: "Other organisation campus") ].each do |outside|
      get workspace_campus_path(outside)
      assert_redirected_to workspace_campuses_path
      patch workspace_campus_path(outside), params: { modal: "1", campus: { display_name: "Attempted change" } }
      assert_redirected_to workspace_campuses_path
      refute_equal "Attempted change", outside.reload.display_name
    end
  end

  test "teacher cannot read or edit campus profile" do
    teacher = create_user!(name: "Campus Teacher", phone: "+233200099873", phone_verified_at: Time.current)
    membership = create_membership!(user: teacher, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[teacher])
    sign_in!(teacher, membership)
    get workspace_campus_path(@campus)
    assert_redirected_to workspace_path
    patch workspace_campus_path(@campus), params: { campus: { display_name: "Attempted change" } }
    assert_redirected_to workspace_path
    assert_equal "A1 Main", @campus.reload.display_name
  end

  private

  def sign_in!(user, membership)
    session = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end
end
