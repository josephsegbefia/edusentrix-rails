# frozen_string_literal: true

require "test_helper"

class WorkspaceCampusDirectoryRefreshTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Campus Directory Owner", phone: "+233200099911", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end

  test "directory uses reusable campus cards pagination and add dialog" do
    get workspace_campuses_path
    assert_response :success
    assert_select "main h1", "Campuses"
    assert_select ".es-campus-card", count: 2
    assert_select ".es-pagination"
    assert_select "#add-campus-dialog.es-dialog"
    assert_select 'input[aria-label="Search campuses by name, location or school"]'
    get workspace_campuses_path(view: "table")
    assert_select "caption", text: "Campus directory"
  end

  test "invalid modal creation keeps entered fields and opens validation context" do
    assert_no_difference "Campus.count" do
      post workspace_campuses_path, params: { modal: "1", campus: { school_id: @graph[:school_a1].id, display_name: "", location_label: "North Ridge", contact_email: "office@example.test" } }
    end
    assert_response :unprocessable_entity
    assert_select "#add-campus-dialog:not([hidden])"
    assert_select ".es-form-errors", text: /Display name/
    assert_select 'input[name="campus[location_label]"][value="North Ridge"]'
  end

  test "modal creation stays school bound and uses existing manager audit" do
    assert_difference "Campus.count", 1 do
      post workspace_campuses_path, params: { modal: "1", campus: { school_id: @graph[:school_a1].id, display_name: "North Campus", location_label: "North Ridge" } }
    end
    campus = Campus.find_by!(display_name: "North Campus")
    assert_redirected_to workspace_campus_path(campus)
    assert_equal @graph[:org_a].id, campus.organisation_id
    assert AuditEvent.exists?(resource_id: campus.id, action: "campuses.create")
    assert_no_difference "Campus.count" do
      post workspace_campuses_path, params: { modal: "1", campus: { school_id: @graph[:school_a2].id, display_name: "Outside" } }
    end
    assert_response :unprocessable_entity
    assert_select "#add-campus-dialog:not([hidden])"
  end

  test "pagination clamps and school filter labels do not reveal outside names" do
    25.times { |index| Campus.create!(school: @graph[:school_a1], display_name: "Learning site #{index}") }
    directory = Institutions::CampusDirectory.new(scope: Campus.where(school: @graph[:school_a1]), params: { page: 999 })
    assert_equal 2, directory.page
    assert_equal 3, directory.rows.size
    outside = Institutions::CampusDirectory.new(scope: Campus.where(school: @graph[:school_a1]), params: { school_id: @graph[:school_b1].id })
    assert_equal 0, outside.total_count
    refute_includes outside.active_filter_chips.map { |chip| chip[:label] }.join, @graph[:school_b1].display_name
  end
end
