# frozen_string_literal: true

require "test_helper"

class WorkspaceHomeCardsTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @owner = create_user!(name: "Home Owner", phone: "+233200099811", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @school, scope_type: "school", roles: %w[school_owner])
    sign_in_as!(@owner, @membership)
  end

  test "home composes shared cards and preserves honest empty states" do
    get workspace_path
    assert_response :success
    assert_select ".es-hero-card h1", text: "Hello, Home"
    assert_select ".es-metric-card", count: 4
    assert_select ".es-home__essential .es-checklist__row", count: 3
    assert_select ".es-home__academic .es-checklist__row", count: 5
    assert_select ".es-home__actions .es-action-tile", count: 4
    assert_select ".es-home__solutions .es-empty__title", text: "No saved interests yet."
    assert_select ".es-home__activity .es-empty__title", text: "No recent activity yet."
    assert_select ".es-details-card", count: 0
    assert_select '.es-hero-card img[src*="school-setup-welcome"]', count: 1
    assert_select ".es-home .es-panel, .es-home .es-stat-card", count: 0
  end

  test "counts and activity remain isolated to the current school" do
    Student.create!(organisation: @graph[:org_a], school: @school, given_name: "Local", family_name: "Learner", status: "active")
    Student.create!(organisation: @graph[:org_b], school: @graph[:school_b1], given_name: "Other", family_name: "Learner", status: "active")
    AuditEvent.create!(organisation: @graph[:org_b], school: @graph[:school_b1], action: "students.register", resource_type: "Foreign confidential record", occurred_at: Time.current, outcome: "success")
    get workspace_path
    assert_response :success
    assert_select ".es-metric-card[href=?] .es-metric-card__value", workspace_students_path, text: "1"
    assert_no_match(/Foreign confidential record/, response.body)
  end

  test "saved interests remain separate from commercial entitlements" do
    @school.update!(solution_interests: %w[finance timetable])
    entitle!(organisation: @graph[:org_a], school: @school, solution_key: "attendance")
    get workspace_path
    assert_response :success
    assert_select ".es-resource-card", count: 2
    assert_select ".es-resource-card .es-badge--brand", text: "Interest saved", count: 2
    assert_select ".es-resource-card .es-badge--neutral", text: "Explore only", count: 2
    assert_select ".es-card-status .es-badge--success", text: "Attendance"
    assert_select ".es-card-note", text: /does not activate/
    assert_no_match(/Buy now|Start subscription/, response.body)
  end

  test "academic calendar and readiness use the persisted year and periods" do
    year = AcademicYear.create!(organisation: @graph[:org_a], school: @school, name: "2026/2027", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active")
    AcademicPeriod.create!(organisation: @graph[:org_a], school: @school, academic_year: year, name: "Term 1", starts_on: year.starts_on, ends_on: Date.new(2026, 12, 18), period_kind: "term", position: 1, status: "current")
    get workspace_path
    assert_response :success
    assert_select ".es-details-card dd", text: "2026/2027"
    assert_select ".es-details-card dd", text: "Term 1"
    assert_select '.es-home__academic [role="progressbar"][aria-valuenow="1"][aria-valuemax="5"]'
  end

  test "teacher context does not acquire management links through reusable cards" do
    teacher = create_user!(name: "Home Teacher", phone: "+233200099812", phone_verified_at: Time.current)
    membership = create_membership!(user: teacher, organisation: @graph[:org_a], school: @school, scope_type: "school", roles: %w[teacher])
    sign_in_as!(teacher, membership)
    get workspace_path
    assert_response :success
    assert_select ".es-home__academic", count: 0
    assert_select ".es-action-tile[href=?]", register_workspace_students_path, count: 0
    assert_select ".es-metric-card[href=?]", workspace_students_path, count: 0
    assert_select '.es-home__essential a[href*="edit=1"]', count: 0
  end

  test "invitation summary exposes the real pending count and authorized review link" do
    Invitation.create!(organisation: @graph[:org_a], school: @school, invited_by: @owner,
                       destination_e164: "+233200099819", role_key: "teacher", scope_type: "school",
                       token_digest: SecureRandom.hex(32), expires_at: 1.day.from_now)
    get workspace_path
    assert_response :success
    assert_select ".es-card-summary__value strong", text: "1"
    assert_select ".es-card-summary__value", text: "1 open invitation"
    assert_select ".es-card-summary a[href=?]", workspace_invitations_path, text: "Review"
  end

  test "recent activity spans the home width and paginates four updates at a time" do
    6.times do |index|
      AuditEvent.create!(
        organisation: @graph[:org_a],
        school: @school,
        actor: @owner,
        action: "students.register",
        resource_type: "Student",
        occurred_at: index.minutes.ago,
        outcome: "success"
      )
    end

    get workspace_path
    assert_response :success
    assert_select ".es-home > .es-home__activity"
    assert_select ".es-home__activity .es-card-feed__item", count: 4
    assert_select ".es-home__activity .es-badge", text: "6 updates"
    assert_select ".es-home__activity .es-pagination__summary", text: /Showing 1–4 of 6 updates/
    assert_select '.es-home__activity .es-pagination a[rel="next"][href*=?]', "activity_page=2"

    get workspace_path(activity_page: 2)
    assert_response :success
    assert_select ".es-home__activity .es-card-feed__item", count: 2
    assert_select ".es-home__activity .es-pagination__summary", text: /Showing 5–6 of 6 updates/
  end

  private

  def sign_in_as!(user, membership)
    issue = Auth::SessionManager.create_session!(user: user, membership: membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = issue.raw_token
  end
end
