# frozen_string_literal: true

require "test_helper"

module Institutions
  class ExperienceTest < ActiveSupport::TestCase
    include PlatformFixtureHelper

    setup do
      create_country!(code: "GH")
      @org = Organisation.create!(
        display_name: "Independent Test Org",
        country_code: "GH",
        default_timezone: "Africa/Accra",
        governance_mode: "independent_school"
      )
      @school = School.create!(
        organisation: @org,
        display_name: "Solo School",
        school_classification: "primary",
        country_code: "GH",
        timezone: "Africa/Accra"
      )
      @campus = Campus.create!(school: @school, display_name: "Main")
      @owner = create_user!(name: "Owner", phone: "+233200009901", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @owner,
        organisation: @org,
        scope_type: "school",
        school: @school,
        roles: %w[school_owner]
      )
      @gate = Authorization::Gate.new(
        actor: @owner,
        membership: @membership,
        organisation: @org,
        school: @school,
        campus: @campus
      )
    end

    test "independent single campus hides organisation and schools directory" do
      exp = Experience.new(organisation: @org, membership: @membership, school: @school, gate: @gate)
      assert exp.independent_school?
      assert exp.consolidate_campus_into_profile?
      refute exp.show_organisation_nav?
      refute exp.show_schools_directory?
      assert exp.show_school_profile_nav?
      refute exp.show_campuses_nav?
      assert_equal "independent_single_campus", exp.presentation_mode
    end

    test "independent multi campus shows campuses nav" do
      Campus.create!(school: @school, display_name: "East")
      exp = Experience.new(organisation: @org, membership: @membership, school: @school, gate: @gate)
      assert exp.multi_campus?
      assert exp.show_campuses_nav?
      assert_equal "independent_multi_campus", exp.presentation_mode
    end

    test "educational organisation with org scope shows org and schools" do
      @org.update!(governance_mode: "educational_organisation")
      org_user = create_user!(name: "Org Owner", phone: "+233200009902", phone_verified_at: Time.current)
      org_membership = create_membership!(
        user: org_user,
        organisation: @org,
        scope_type: "organisation",
        roles: %w[organisation_owner]
      )
      gate = Authorization::Gate.new(
        actor: org_user,
        membership: org_membership,
        organisation: @org,
        school: nil,
        campus: nil
      )
      exp = Experience.new(organisation: @org, membership: org_membership, school: nil, gate: gate)
      assert exp.show_organisation_nav?
      assert exp.show_schools_directory?
      refute exp.show_school_profile_nav?
      assert_equal "educational_organisation", exp.presentation_mode
    end

    test "school-scoped admin in educational org stays school-focused" do
      @org.update!(governance_mode: "educational_organisation")
      School.create!(
        organisation: @org,
        display_name: "Sibling School",
        school_classification: "secondary",
        country_code: "GH",
        timezone: "Africa/Accra"
      )
      exp = Experience.new(organisation: @org, membership: @membership, school: @school, gate: @gate)
      refute exp.show_organisation_nav?
      refute exp.show_schools_directory?
      assert exp.show_school_profile_nav?
    end

    test "one-school educational organisation retains org capabilities for org-scoped actors" do
      @org.update!(governance_mode: "educational_organisation")
      assert_equal 1, @org.schools.count
      org_user = create_user!(name: "Group Admin", phone: "+233200009903", phone_verified_at: Time.current)
      org_membership = create_membership!(
        user: org_user,
        organisation: @org,
        scope_type: "organisation",
        roles: %w[organisation_owner]
      )
      gate = Authorization::Gate.new(
        actor: org_user,
        membership: org_membership,
        organisation: @org,
        school: @school,
        campus: nil
      )
      exp = Experience.new(organisation: @org, membership: org_membership, school: @school, gate: gate)
      assert exp.show_organisation_nav?
      assert exp.show_schools_directory?
    end
  end
end
