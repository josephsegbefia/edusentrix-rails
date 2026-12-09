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
    end

    test "campus membership cannot list sibling campus students" do
      scope = Authorization::ResourceScope.new(
        membership: @membership,
        organisation: @org,
        school: @school
      )
      ids = scope.relation(Student).pluck(:id)
      assert_includes ids, @student_main.id
      refute_includes ids, @student_east.id
      assert scope.allows_record?(@student_main)
      refute scope.allows_record?(@student_east)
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
