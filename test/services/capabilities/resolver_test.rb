# frozen_string_literal: true

require "test_helper"

module Capabilities
  class ResolverTest < ActiveSupport::TestCase
    setup do
      @graph = build_org_graph!
      @school = @graph[:school_a1]
      @owner = create_user!(name: "Capability Owner", phone: "+233241000963", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @owner,
        organisation: @graph[:org_a],
        scope_type: "school",
        school: @school,
        roles: %w[school_owner]
      )
      @gate = Authorization::Gate.new(
        actor: @owner,
        membership: @membership,
        organisation: @graph[:org_a],
        school: @school
      )
      @resolver = Resolver.new(gate: @gate, organisation: @graph[:org_a], school: @school)
    end

    test "planned solution is not operation available" do
      entitle!(organisation: @graph[:org_a], school: @school, solution_key: "finance")
      decision = @resolver.decide("finance.operate")

      refute decision.implemented
      refute decision.operation_available
      assert decision.entitled
      assert decision.authorized
      assert decision.prerequisites.any?
      assert_equal "not_implemented", decision.reason
    end

    test "finance readiness does not require subject offerings" do
      year = AcademicYear.create!(
        organisation: @graph[:org_a], school: @school, name: "2026/27",
        starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active"
      )
      level = EducationLevel.create!(
        organisation: @graph[:org_a], school: @school, country_code: "GH", name: "Primary", key: "p",
        band: "primary", status: "active", position: 1
      )
      ClassSection.create!(
        organisation: @graph[:org_a], school: @school, campus: @graph[:campus_a1_main],
        academic_year: year, education_level: level, name: "P", status: "active"
      )
      Student.create!(
        organisation: @graph[:org_a], school: @school, primary_campus: @graph[:campus_a1_main],
        given_name: "Fee", family_name: "Payer", status: "active"
      )

      decision = @resolver.decide("finance.operate")
      assert decision.prerequisites_met
    end
  end
end