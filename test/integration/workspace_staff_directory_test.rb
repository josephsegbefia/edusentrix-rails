# frozen_string_literal: true

require "test_helper"

class WorkspaceStaffDirectoryTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Staff", phone: "+233241000921", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    sign_in!(@owner, @membership)

    @teacher = StaffMember.create!(
      organisation: @organisation, school: @school,
      display_name: "Kojo Mensah", staff_category: "teacher", employment_status: "active",
      contact_email: "kojo@school.test", employee_code: "KM01"
    )
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "staff index renders teacher directory chrome" do
    get workspace_staff_members_path(view: "cards")
    assert_response :success
    assert_match(/Staff Directory/i, response.body)
    assert_match(/Total Staff/, response.body)
    assert_match(/Kojo Mensah/, response.body)
    assert_match(/Homeroom/, response.body)
    assert_match(/Add staff member/, response.body)
    assert_match(/Export/, response.body)
  end

  test "table view and active tab work" do
    StaffMember.create!(
      organisation: @organisation, school: @school,
      display_name: "Inactive Person", staff_category: "support", employment_status: "inactive"
    )

    get workspace_staff_members_path(view: "table", tab: "active")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(/Kojo Mensah/, response.body)
    refute_match(/Inactive Person/, response.body)
  end

  test "export downloads csv" do
    get export_workspace_staff_members_path
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "Kojo Mensah"
  end

  test "import creates staff rows" do
    file = Tempfile.new([ "staff", ".csv" ])
    file.write(<<~CSV)
      display_name,staff_category,employment_status,employee_code
      New Teacher,teacher,active,NT99
    CSV
    file.rewind

    post import_workspace_staff_members_path, params: {
      csv_file: Rack::Test::UploadedFile.new(file.path, "text/csv")
    }
    review = ImportReview.find_by!(school_id: @school.id, import_type: "staff", actor_id: @owner.id, status: "staged")

    assert_difference -> { StaffMember.where(school_id: @school.id).count }, 1 do
      post import_workspace_staff_members_path, params: { confirm: "1", import_review_id: review.id }
    end

    assert_redirected_to workspace_staff_members_path
    assert StaffMember.exists?(school_id: @school.id, employee_code: "NT99")
  ensure
    file.close!
  end

  test "import without confirm previews and does not mutate" do
    file = Tempfile.new([ "staff-preview", ".csv" ])
    file.write(<<~CSV)
      display_name,staff_category,employment_status,employee_code,subjects,homerooms
      Preview Teacher,teacher,active,PV01,Math,P1A
    CSV
    file.rewind

    assert_no_difference -> { StaffMember.where(school_id: @school.id).count } do
      post import_workspace_staff_members_path, params: {
        csv_file: Rack::Test::UploadedFile.new(file.path, "text/csv")
      }
    end
    assert_redirected_to workspace_staff_members_path(import_preview: 1)
    assert_match(/Preview ready/, flash[:notice].to_s)
    assert_match(/rejected/, flash[:notice].to_s)
    assert_match(/subjects/, flash[:notice].to_s)
  ensure
    file.close!
  end
end
