# frozen_string_literal: true

require "test_helper"

class Family::AccessPolicyTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    @graph = build_org_graph!
    @school = @graph[:school_a1]
    @user = create_user!(name: "Parent", email: "parent-portal@example.com")
    @guardian = Guardian.create!(organisation: @graph[:org_a], school: @school, display_name: "Parent One", status: "active", user_id: @user.id)
    @student = Student.create!(organisation: @graph[:org_a], school: @school, given_name: "Ada", family_name: "Mensah", status: "active")
  end

  test "guardian record alone does not grant portal access" do
    GuardianRelationship.create!(
      organisation: @graph[:org_a], school: @school, guardian: @guardian, student: @student,
      relationship_type: "parent", status: "active", portal_access_authorized: false
    )
    policy = Family::AccessPolicy.new(user: @user)
    assert_equal :security_blocked, policy.disposition
    assert_not policy.can_access_portal?
    assert_not policy.can_view_student?(@student)
  end

  test "emergency contact is not entitled even when flagged" do
    GuardianRelationship.create!(
      organisation: @graph[:org_a], school: @school, guardian: @guardian, student: @student,
      relationship_type: "emergency_contact", status: "active", portal_access_authorized: true, emergency_contact: true
    )
    policy = Family::AccessPolicy.new(user: @user)
    assert_not policy.can_access_portal?
  end

  test "isolated verified parent relationship grants limited access without product activation" do
    GuardianRelationship.create!(
      organisation: @graph[:org_a], school: @school, guardian: @guardian, student: @student,
      relationship_type: "parent", status: "active", portal_access_authorized: true, legal_guardian: true
    )
    policy = Family::AccessPolicy.new(user: @user)
    assert_equal :isolated_verified_only, policy.disposition
    assert policy.can_access_portal?
    assert policy.can_view_student?(@student)
    other = Student.create!(organisation: @graph[:org_a], school: @school, given_name: "Kojo", family_name: "Mensah", status: "active")
    assert_not policy.can_view_student?(other)
  end
end
