# frozen_string_literal: true

require "test_helper"

module Workspace
  class DashboardPresenterTest < ActiveSupport::TestCase
    Helpers = Struct.new(
      :workspace_students_path, :workspace_staff_members_path, :workspace_class_sections_path,
      :workspace_campuses_path, :workspace_teaching_classes_path, :workspace_teaching_subjects_path,
      :workspace_teaching_students_path, :workspace_teaching_profile_path,
      keyword_init: true
    )

    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus_main = @graph[:campus_a1_main]
      @campus_east = @graph[:campus_a1_east]
      @helpers = Helpers.new(
        workspace_students_path: "/workspace/students",
        workspace_staff_members_path: "/workspace/staff_members",
        workspace_class_sections_path: "/workspace/class_sections",
        workspace_campuses_path: "/workspace/campuses",
        workspace_teaching_classes_path: "/workspace/teaching/classes",
        workspace_teaching_subjects_path: "/workspace/teaching/subjects",
        workspace_teaching_students_path: "/workspace/teaching/students",
        workspace_teaching_profile_path: "/workspace/teaching/profile"
      )
      seed_campus_records!
    end


    test "campus membership stats use scoped counts only" do
      user = create_user!(name: "Campus Dashboard", phone: "+233241000961", phone_verified_at: Time.current)
      membership = create_membership!(
        user: user,
        organisation: @org,
        scope_type: "campus",
        school: @school,
        campus: @campus_main,
        roles: %w[school_administrator]
      )
      gate = Authorization::Gate.new(
        actor: user,
        membership: membership,
        organisation: @org,
        school: @school,
        campus: @campus_main
      )
      presenter = DashboardPresenter.new(
        user: user,
        membership: membership,
        organisation: @org,
        school: @school,
        campus: @campus_main,
        gate: gate,
        helpers: @helpers
      )

      labels = presenter.stats.map(&:label)
      assert_includes labels, "Students"
      assert_equal 1, presenter.stats.find { |stat| stat.label == "Students" }.value
      assert_equal 1, presenter.stats.find { |stat| stat.label == "Teachers & staff" }.value
      assert_equal 1, presenter.stats.find { |stat| stat.label == "Classes" }.value
      refute_includes labels, "Campuses"
    end

    test "teacher dashboard omits unauthorized stat tiles" do
      user = create_user!(name: "Teacher Dashboard", phone: "+233241000962", phone_verified_at: Time.current)
      membership = create_membership!(
        user: user,
        organisation: @org,
        scope_type: "school",
        school: @school,
        roles: %w[teacher]
      )
      gate = Authorization::Gate.new(
        actor: user,
        membership: membership,
        organisation: @org,
        school: @school
      )
      presenter = DashboardPresenter.new(
        user: user,
        membership: membership,
        organisation: @org,
        school: @school,
        campus: nil,
        gate: gate,
        helpers: @helpers
      )

      labels = presenter.stats.map(&:label)
      assert_equal [ "My classes", "My subjects", "My students" ], labels
      assert_empty presenter.recent_activity
      assert presenter.teacher_focus?
      assert_empty presenter.essential_checklist
    end

    test "recent activity paginates four items with a stable total" do
      user = create_user!(name: "Activity Owner", phone: "+233241000963", phone_verified_at: Time.current)
      membership = create_membership!(
        user: user,
        organisation: @org,
        scope_type: "school",
        school: @school,
        roles: %w[school_owner]
      )
      gate = Authorization::Gate.new(
        actor: user,
        membership: membership,
        organisation: @org,
        school: @school
      )
      5.times do |index|
        AuditEvent.create!(
          organisation: @org,
          school: @school,
          actor: user,
          action: "students.register",
          resource_type: "Student",
          occurred_at: index.minutes.ago,
          outcome: "success"
        )
      end
      presenter = DashboardPresenter.new(
        user: user,
        membership: membership,
        organisation: @org,
        school: @school,
        campus: nil,
        gate: gate,
        helpers: @helpers
      )

      assert_equal 5, presenter.recent_activity_total_count
      assert_equal 4, presenter.recent_activity(page: 1).size
      assert_equal 1, presenter.recent_activity(page: 2).size
      assert_equal 1, presenter.recent_activity(page: 99).size
    end

    private

    def seed_campus_records!
      @student_main = Student.create!(
        organisation: @org, school: @school, primary_campus: @campus_main,
        given_name: "Dash", family_name: "Main", status: "active"
      )
      Student.create!(
        organisation: @org, school: @school, primary_campus: @campus_east,
        given_name: "Dash", family_name: "East", status: "active"
      )
      StaffMember.create!(
        organisation: @org, school: @school, campus: @campus_main,
        display_name: "Staff Main", staff_category: "teacher", employment_status: "active"
      )
      StaffMember.create!(
        organisation: @org, school: @school, campus: @campus_east,
        display_name: "Staff East", staff_category: "teacher", employment_status: "active"
      )
      year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2026/27", starts_on: Date.new(2026, 9, 1),
        ends_on: Date.new(2027, 7, 31), status: "active"
      )
      level = EducationLevel.create!(
        organisation: @org, school: @school, country_code: "GH", name: "Primary 6", key: "p6",
        band: "primary", status: "active", position: 1
      )
      ClassSection.create!(
        organisation: @org, school: @school, campus: @campus_main, academic_year: year,
        education_level: level, name: "P6 Main", status: "active"
      )
      ClassSection.create!(
        organisation: @org, school: @school, campus: @campus_east, academic_year: year,
        education_level: level, name: "P6 East", status: "active"
      )
    end
  end
end