# frozen_string_literal: true

require "test_helper"

class Workspace::TimetableConfigurationTest < ActionDispatch::IntegrationTest
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/27 TT UI", status: "active", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31))
    @owner = create_user!(name: "Owner TT", email: "owner-tt@example.com", phone: "+233200000202")
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[school_owner])
    entitle!(organisation: @graph[:org_a], school: @school, solution_key: "timetable")
    sign_in_as!(@owner, @membership)
  end

  test "owner can create calendar configure period and view readiness" do
    post workspace_timetable_calendars_path, params: {
      timetable_calendar: {
        name: "Primary grid",
        academic_year_id: @year.id,
        teaching_days: %w[1 2 3 4 5]
      }
    }
    assert_response :redirect
    calendar = Timetable::Calendar.find_by!(name: "Primary grid", school_id: @school.id)

    post workspace_timetable_calendar_time_slots_path(calendar), params: {
      timetable_time_slot: {
        code: "P1", label: "Period 1", slot_kind: "teaching", position: 1,
        starts_at_local: "08:00", ends_at_local: "08:40", duration_minutes: 40
      }
    }
    assert_response :redirect

    get workspace_timetable_calendar_path(calendar)
    assert_response :success
    assert_match "Scheduling readiness", response.body
    assert_no_match(/Generate timetable/i, response.body)
  end

  test "teacher without configure cannot create calendar" do
    teacher = create_user!(name: "T", email: "t-tt-ui@example.com", phone: "+233200000203")
    membership = create_membership!(user: teacher, organisation: @graph[:org_a], scope_type: "school", school: @school, roles: %w[teacher])
    sign_in_as!(teacher, membership)
    post workspace_timetable_calendars_path, params: {
      timetable_calendar: { name: "Blocked", academic_year_id: @year.id, teaching_days: %w[1] }
    }
    assert_response :redirect
    assert_nil Timetable::Calendar.find_by(name: "Blocked", school_id: @school.id)
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end

