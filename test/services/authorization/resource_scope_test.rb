# frozen_string_literal: true

require "test_helper"

module Authorization
  class ResourceScopeTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @org = @graph[:org_a]
      @school = @graph[:school_a1]
      @campus_main = @graph[:campus_a1_main]
      @campus_east = @graph[:campus_a1_east]
      @user = create_user!(name: "Campus Admin", phone: "+233241000931", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @user,
        organisation: @org,
        scope_type: "campus",
        school: @school,
        campus: @campus_main,
        roles: %w[school_administrator]
      )
      @student_main = Student.create!(
        organisation: @org, school: @school, primary_campus: @campus_main,
        given_name: "Ada", family_name: "Main", status: "active"
      )
      @student_east = Student.create!(
        organisation: @org, school: @school, primary_campus: @campus_east,
        given_name: "Eve", family_name: "East", status: "active"
      )
      @staff_main = StaffMember.create!(
        organisation: @org, school: @school, campus: @campus_main,
        display_name: "Staff Main", staff_category: "teacher", employment_status: "active"
      )
      @staff_east = StaffMember.create!(
        organisation: @org, school: @school, campus: @campus_east,
        display_name: "Staff East", staff_category: "teacher", employment_status: "active"
      )
      @year = AcademicYear.create!(
        organisation: @org, school: @school, name: "2025/26", starts_on: Date.new(2025, 9, 1),
        ends_on: Date.new(2026, 7, 31), status: "active"
      )
      @level = EducationLevel.create!(
        organisation: @org, school: @school, country_code: "GH", name: "Primary 5", key: "p5",
        band: "primary", status: "active", position: 1
      )
      @class_main = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus_main, academic_year: @year,
        education_level: @level, name: "P5 Main", status: "active"
      )
      @class_east = ClassSection.create!(
        organisation: @org, school: @school, campus: @campus_east, academic_year: @year,
        education_level: @level, name: "P5 East", status: "active"
      )
    end

    def campus_scope
      Authorization::ResourceScope.new(
        membership: @membership,
        organisation: @org,
        school: @school
      )
    end

    test "campus membership cannot list sibling campus students" do
      scope = campus_scope
      ids = scope.relation(Student).pluck(:id)
      assert_includes ids, @student_main.id
      refute_includes ids, @student_east.id
      assert scope.allows_record?(@student_main)
      refute scope.allows_record?(@student_east)
    end

    test "campus membership hides sibling staff classes and campuses" do
      scope = campus_scope
      staff_ids = scope.relation(StaffMember).pluck(:id)
      assert_includes staff_ids, @staff_main.id
      refute_includes staff_ids, @staff_east.id

      class_ids = scope.relation(ClassSection).pluck(:id)
      assert_includes class_ids, @class_main.id
      refute_includes class_ids, @class_east.id

      campus_ids = scope.relation(Campus).pluck(:id)
      assert_equal [ @campus_main.id ], campus_ids
    end

    test "school membership is not restricted by invented campus" do
      school_user = create_user!(name: "School Admin", phone: "+233241000932", phone_verified_at: Time.current)
      school_membership = create_membership!(
        user: school_user,
        organisation: @org,
        scope_type: "school",
        school: @school,
        roles: %w[school_owner]
      )
      scope = Authorization::ResourceScope.new(
        membership: school_membership,
        organisation: @org,
        school: @school,
        campus: @campus_main
      )
      ids = scope.relation(Student).pluck(:id)
      assert_includes ids, @student_main.id
      assert_includes ids, @student_east.id
    end
  end
end
