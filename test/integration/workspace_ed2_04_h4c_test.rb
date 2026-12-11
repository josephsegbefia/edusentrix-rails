# frozen_string_literal: true

require "test_helper"

class WorkspaceEd204H4cTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Owner H4C", phone: "+233241000601", phone_verified_at: Time.current)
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
  end

  def sign_in!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end

  test "guardian search returns select options and finds guardian beyond initial page" do
    55.times do |index|
      Guardian.create!(
        organisation: @organisation,
        school: @school,
        display_name: format("Directory Guardian %03d", index + 1),
        status: "active"
      )
    end
    distant = Guardian.create!(
      organisation: @organisation,
      school: @school,
      display_name: "Zephyr H4C Target Guardian",
      contact_phone_e164: "+233209990001",
      status: "active"
    )

    get guardian_search_workspace_students_path, as: :json
    assert_response :success
    body = JSON.parse(response.body)
    assert body["options"].is_a?(Array)
    assert_equal 20, body["options"].size
    assert body["options"].all? { |opt| opt.key?("value") && opt.key?("label") }
    refute_includes body["options"].map { |o| o["value"] }, distant.id

    get guardian_search_workspace_students_path, params: { q: "Zephyr H4C" }, as: :json
    assert_response :success
    searched = JSON.parse(response.body)
    assert_equal 1, searched["options"].size
    assert_equal distant.id, searched["options"].first["value"]
    assert_match(/Zephyr/, searched["options"].first["label"])
  end

  test "registration rejects unauthorized guardian on complete" do
    foreign_guardian = Guardian.create!(
      organisation: @graph[:org_b],
      school: @graph[:school_b1],
      display_name: "Foreign Guardian",
      status: "active"
    )

    patch register_workspace_students_path, params: {
      step: "personal",
      personal: { given_name: "Child", family_name: "H4C" }
    }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: {
      step: "guardians",
      guardians: {
        entries: [
          {
            guardian_id: foreign_guardian.id,
            relationship_type: "parent",
            legal_guardian: "1"
          }
        ]
      }
    }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: { step: "additional", additional: { notes: "" } }
    follow_redirect! if response.redirect?

    assert_no_difference -> { Student.where(school_id: @school.id, family_name: "H4C").count } do
      post register_complete_workspace_students_path
    end
    assert_response :redirect
    assert_match(/Couldn't find Guardian|not found|authorized|available/i, flash[:alert].to_s)
  end

  test "selected guardian persists in registration draft across steps" do
    guardian = Guardian.create!(
      organisation: @organisation,
      school: @school,
      display_name: "Draft Persist Guardian",
      status: "active"
    )

    patch register_workspace_students_path, params: {
      step: "personal",
      personal: { given_name: "Draft", family_name: "Child" }
    }
    follow_redirect! if response.redirect?

    patch register_workspace_students_path, params: {
      step: "guardians",
      guardians: {
        entries: [
          { guardian_id: guardian.id, relationship_type: "parent", legal_guardian: "1" }
        ]
      }
    }
    follow_redirect! if response.redirect?

    get register_workspace_students_path(step: "review")
    assert_response :success
    assert_match(/Draft Persist Guardian/, response.body)

    draft = StudentRegistrationDraft.order(created_at: :desc).first
    assert_equal guardian.id, draft.payload.dig("guardians", 0, "guardian_id")
  end

  test "enrol unplaced student via profile action" do
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Enrol Action Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @graph[:campus_a1_main]
    student = Student.create!(
      organisation: @organisation, school: @school,
      given_name: "Needs", family_name: "Enrolment", status: "active"
    )

    post enrol_workspace_student_path(student), params: {
      campus_id: campus.id,
      academic_year_id: year.id,
      enrolled_on: Date.current
    }
    assert_redirected_to workspace_student_path(student)
    student.reload
    assert_equal 1, student.enrolments.active.count
    assert_equal campus.id, student.primary_campus_id
  end

  test "change class via profile keeps historical placement" do
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Class Change Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    campus = @graph[:campus_a1_main]
    Institutions::EducationLevelSeeder.seed_for_school!(@school)
    level = @school.education_levels.active.first
    class_a = ClassSection.create!(
      organisation: @organisation, school: @school, campus: campus, academic_year: year,
      education_level: level, name: "J1A", status: "active"
    )
    class_b = ClassSection.create!(
      organisation: @organisation, school: @school, campus: campus, academic_year: year,
      education_level: level, name: "J1B", status: "active"
    )
    student = Student.create!(
      organisation: @organisation, school: @school, primary_campus: campus,
      given_name: "Class", family_name: "Mover", status: "active"
    )
    enrolment = Enrolment.create!(
      organisation: @organisation, school: @school, campus: campus, student: student,
      academic_year: year, status: "active", enrolled_on: Date.current
    )
    ClassPlacement.create!(
      organisation: @organisation, school: @school, enrolment: enrolment,
      class_section: class_a, status: "current", placed_on: Date.current
    )

    post change_class_workspace_student_path(student), params: {
      enrolment_id: enrolment.id,
      class_section_id: class_b.id,
      placed_on: Date.current
    }
    assert_redirected_to workspace_student_path(student)
    enrolment.reload
    assert_equal 2, enrolment.class_placements.count
    assert_equal "historical", enrolment.class_placements.find_by(class_section_id: class_a.id).status
    assert_equal "current", enrolment.class_placements.find_by(class_section_id: class_b.id).status
  end

  test "link guardian rejects foreign guardian" do
    student = Student.create!(
      organisation: @organisation, school: @school,
      given_name: "Guardian", family_name: "Link", status: "active"
    )
    foreign = Guardian.create!(
      organisation: @graph[:org_b], school: @graph[:school_b1],
      display_name: "Outside Guardian", status: "active"
    )

    post link_guardian_workspace_student_path(student), params: {
      guardian_id: foreign.id,
      relationship_type: "parent",
      legal_guardian: "1"
    }
    assert_redirected_to workspace_student_path(student)
    assert_match(/Couldn't find Guardian|not found|scope|authorized/i, flash[:alert].to_s)
    assert_equal 0, student.guardian_relationships.count
  end

  test "student update blocks primary campus change while actively enrolled elsewhere" do
    year = AcademicYear.create!(
      organisation: @organisation, school: @school, name: "Campus Guard Year",
      starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
    )
    main = @graph[:campus_a1_main]
    east = @graph[:campus_a1_east]
    student = Student.create!(
      organisation: @organisation, school: @school, primary_campus: main,
      given_name: "Campus", family_name: "Guard", status: "active"
    )
    Enrolment.create!(
      organisation: @organisation, school: @school, campus: main, student: student,
      academic_year: year, status: "active", enrolled_on: Date.current
    )

    patch workspace_student_path(student), params: {
      student: { primary_campus_id: east.id }
    }
    assert_response :unprocessable_entity
    assert_equal main.id, student.reload.primary_campus_id
  end
end