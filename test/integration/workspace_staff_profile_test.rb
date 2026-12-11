# frozen_string_literal: true

require "test_helper"

class WorkspaceStaffProfileTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @school, @campus = @graph.values_at(:school_a1, :campus_a1_main)
    @owner = create_user!(name: "Staff Profile Owner", phone: "+233200099891", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @school, scope_type: "school", roles: %w[school_owner])
    sign_in!(@owner, @membership)
    @staff = StaffMember.create!(organisation: @graph[:org_a], school: @school, campus: @campus, display_name: "Akosua Mensah", given_name: "Akosua", family_name: "Mensah", employee_code: "T-104", staff_category: "teacher", employment_status: "active", contact_phone_e164: "+233200099892", contact_email: "akosua@example.test", notes: "Coordinates reading activities.")
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/2027", starts_on: "2026-09-01", ends_on: "2027-07-31", status: "active")
    @level = Institutions::EducationLevelConfigurator.new(school: @school).activate!(selected_keys: %w[p1]).first
    @section = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @campus, academic_year: @year, education_level: @level, name: "Primary 1 A", status: "active")
    @subject = Subject.create!(organisation: @graph[:org_a], school: @school, name: "Mathematics", status: "active")
    SubjectOffering.create!(organisation: @graph[:org_a], school: @school, academic_year: @year, education_level: @level, subject: @subject, status: "active")
    @old_adapter = ENV["COMMUNICATIONS_SMS_ADAPTER"]
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway.reset_adapter!
  end

  teardown do
    @old_adapter ? ENV["COMMUNICATIONS_SMS_ADAPTER"] = @old_adapter : ENV.delete("COMMUNICATIONS_SMS_ADAPTER")
    Communications::SmsGateway.reset_adapter!
  end

  test "profile keeps identity contact notes and three shared form dialogs" do
    get workspace_staff_member_path(@staff)
    assert_response :success
    assert_select "main h1", "Akosua Mensah"
    assert_select ".es-details-card--profile", count: 2
    %w[edit-staff-dialog staff-assign-dialog staff-invite-dialog].each { |id| assert_select "##{id}.es-dialog" }
    assert_match(/Coordinates reading activities/, response.body)
    assert_match(/No teaching assignments yet/, response.body)
    assert_no_match(/canonical TeachingAssigner|timetable conflict/, response.body)
  end

  test "invalid edit retains the draft and shows the saved profile behind the modal" do
    patch workspace_staff_member_path(@staff), params: { modal: "1", staff_member: { display_name: "", notes: "Unsaved notes" } }
    assert_response :unprocessable_entity
    assert_select "main h1", "Akosua Mensah"
    assert_select "#edit-staff-dialog:not([hidden])"
    assert_select ".es-form-errors", text: /Display name/
    assert_select "#staff_notes", text: "Unsaved notes"
    assert_equal "Coordinates reading activities.", @staff.reload.notes
  end

  test "editing changes only the staff record and audits the save" do
    assert_no_difference [ "Invitation.count", "Membership.count", "TeachingAssignment.count" ] do
      patch workspace_staff_member_path(@staff), params: { modal: "1", staff_member: { display_name: "Akosua Owusu", contact_email: "akosua.owusu@example.test" } }
    end
    assert_redirected_to workspace_staff_member_path(@staff)
    assert_equal "Akosua Owusu", @staff.reload.display_name
    assert AuditEvent.exists?(resource_id: @staff.id, action: "staff_members.update")
  end

  test "assignment validation stays in its modal then canonical assignment saves" do
    assert_no_difference "TeachingAssignment.count" do
      post assign_workspace_staff_member_path(@staff), params: { modal: "1", academic_year_id: @year.id, assignment_role: "subject_teacher" }
    end
    assert_response :unprocessable_entity
    assert_select "#staff-assign-dialog:not([hidden])"
    assert_select ".es-form-errors", text: /Assign a class, subject, or both/
    assert_difference "TeachingAssignment.count", 1 do
      post assign_workspace_staff_member_path(@staff), params: { modal: "1", academic_year_id: @year.id, class_section_id: @section.id, subject_id: @subject.id, assignment_role: "subject_teacher" }
    end
    assert_redirected_to workspace_staff_member_path(@staff)
  end

  test "invite errors recover and success uses only a simulated staff-bound invitation" do
    assert_no_difference "Invitation.count" do
      post invite_workspace_staff_member_path(@staff), params: { modal: "1", phone: "invalid", role_key: "teacher" }
    end
    assert_response :unprocessable_entity
    assert_select "#staff-invite-dialog:not([hidden])"
    assert_difference "Invitation.count", 1 do
      post invite_workspace_staff_member_path(@staff), params: { modal: "1", phone: @staff.contact_phone_e164, role_key: "teacher" }
    end
    assert_redirected_to workspace_invitations_path
    invitation = Invitation.find_by!(target_staff_member_id: @staff.id)
    assert_equal @campus.id, invitation.campus_id
    assert_equal "simulated", CommunicationDelivery.order(:created_at).last.status
    get workspace_staff_member_path(@staff)
    assert_match(/Invitation pending/, response.body)
    assert_select '[aria-controls="staff-invite-dialog"]', count: 0
  end

  test "linked and non teaching staff show honest eligibility states" do
    @staff.update!(user: @owner, staff_category: "support", notes: nil, contact_email: nil)
    get workspace_staff_member_path(@staff)
    assert_response :success
    assert_match(/Account linked/, response.body)
    assert_match(/No notes added/, response.body)
    assert_select '[aria-controls="staff-invite-dialog"]', count: 0
    assert_select '[aria-controls="staff-assign-dialog"]', count: 0
  end

  test "campus viewer sees only assignments in their campus for a shared staff record" do
    @staff.update!(campus: nil)
    east = ClassSection.create!(organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_east], academic_year: @year, education_level: @level, name: "Private East Class", status: "active")
    assigner = Academics::TeachingAssigner.new(organisation: @graph[:org_a], school: @school)
    [ @section, east ].each { |section| assigner.assign!(staff_member: @staff, academic_year: @year, class_section: section, subject: @subject) }
    viewer = create_user!(name: "Campus Administrator", phone: "+233200099893", phone_verified_at: Time.current)
    membership = create_membership!(user: viewer, organisation: @graph[:org_a], school: @school, campus: @campus, scope_type: "campus", roles: %w[school_administrator])
    sign_in!(viewer, membership)
    get workspace_staff_member_path(@staff)
    assert_response :success
    assert_match(/Primary 1 A/, response.body)
    assert_no_match(/Private East Class/, response.body)
  end

  private

  def sign_in!(user, membership)
    session = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end
end
