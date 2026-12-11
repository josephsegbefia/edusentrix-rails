# frozen_string_literal: true

require "test_helper"

class WorkspaceStudentsDirectoryTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner Students", phone: "+233241000701", phone_verified_at: Time.current)
    @membership = create_membership!(
      user: @owner,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_owner]
    )
    @school = @graph[:school_a1]
    @organisation = @graph[:org_a]
    @campus = @graph[:campus_a1_main]
    sign_in!(@owner, @membership)
    Institutions::EducationLevelSeeder.seed_for_school!(@school)

    @year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Students Dir Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    level = @school.education_levels.active.first
    @section = ClassSection.create!(
      organisation: @organisation, school: @school, campus: @campus, academic_year: @year,
      education_level: level, name: "JHS 1A", status: "active"
    )
    @student = Student.create!(
      organisation: @organisation, school: @school, primary_campus: @campus,
      given_name: "Efua", family_name: "Boateng", student_identifier: "EFB001",
      status: "active", gender: "female"
    )
    enrolment = Enrolment.create!(
      organisation: @organisation, school: @school, campus: @campus, student: @student,
      academic_year: @year, status: "active", enrolled_on: Date.new(2026, 9, 10)
    )
    ClassPlacement.create!(
      organisation: @organisation, school: @school, enrolment: enrolment,
      class_section: @section, status: "current", placed_on: Date.new(2026, 9, 10)
    )
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "directory index renders tabs search filters and cards" do
    get workspace_students_path(tab: "all", view: "cards")
    assert_response :success
    assert_match(/Student Directory/i, response.body)
    assert_match(/All Students/, response.body)
    assert_match(/Unplaced/, response.body)
    refute_match(/Fee Defaulters/, response.body)
    refute_match(/Top Performers/, response.body)
    assert_match(/Efua Boateng/, response.body)
    assert_match(/JHS 1A/, response.body)
    assert_match(/Export/, response.body)
    assert_match(/Import CSV/, response.body)
  end


  test "table view and alumni tab work" do
    Student.create!(
      organisation: @organisation, school: @school, primary_campus: @campus,
      given_name: "Old", family_name: "Grad", student_identifier: "ALM900", status: "alumni"
    )

    get workspace_students_path(tab: "all", view: "table")
    assert_response :success
    assert_match(/es-directory-table/, response.body)
    assert_match(/Efua Boateng/, response.body)

    get workspace_students_path(tab: "alumni")
    assert_response :success
    assert_match(/Old Grad/, response.body)
    refute_match(/Efua Boateng/, response.body)
  end

  test "unplaced tab lists students without active enrolment" do
    Student.create!(
      organisation: @organisation, school: @school, primary_campus: @campus,
      given_name: "Unplaced", family_name: "Learner", student_identifier: "UPL001", status: "active"
    )

    get workspace_students_path(tab: "unplaced")
    assert_response :success
    assert_match(/Unplaced Learner/, response.body)
    refute_match(/Efua Boateng/, response.body)
  end


  test "export downloads csv for current filters" do
    get export_workspace_students_path(tab: "all", q: "Efua")
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "Efua"
    assert_includes response.body, "JHS 1A"
  end

  test "import creates student identity rows" do
    csv = <<~CSV
      given_name,family_name,student_identifier,gender,campus,status
      Kofi,Asante,KAS100,male,A1 Main,active
    CSV

    file = Tempfile.new([ "students", ".csv" ])
    file.write(csv)
    file.rewind

    assert_no_difference -> { Student.where(school_id: @school.id).count } do
      post import_workspace_students_path, params: {
        csv_file: Rack::Test::UploadedFile.new(file.path, "text/csv")
      }
    end
    assert_redirected_to workspace_students_path(import_preview: 1)
    review = ImportReview.find_by!(school_id: @school.id, import_type: "students", actor_id: @owner.id, status: "staged")

    assert_difference -> { Student.where(school_id: @school.id).count }, 1 do
      post import_workspace_students_path, params: { confirm: "1", import_review_id: review.id }
    end

    file.close!

    assert_redirected_to workspace_students_path
    student = Student.find_by!(school_id: @school.id, student_identifier: "KAS100")
    assert_equal "Kofi", student.given_name
    assert_equal @campus.id, student.primary_campus_id
  end
end

