# frozen_string_literal: true

require "test_helper"

module Onboarding
  class ProvisionerTest < ActiveSupport::TestCase
    setup do
      create_country!(code: "GH")
      @user = create_user!(name: "Owner", phone: "+233241111111", phone_verified_at: Time.current)
      @wizard = Wizard.new(user: @user)
      @wizard.continue_step!("school_details", { school_name: "Riverdale Prep", organisation_name: "Riverdale Org" })
      @wizard.continue_step!("country_configuration", { country_code: "GH", timezone: "Africa/Accra" })
      @wizard.continue_step!("institutional_structure", { structure: "independent" })
      @wizard.continue_step!("main_campus", { campus_name: "Main", location_label: "Accra" })
      @wizard.continue_step!("solution_interests", { interests: %w[finance timetable] })
      @wizard.continue_step!("review", { confirmed: true })
    end

    test "provision creates org school campus membership and school_owner role once" do
      membership = Provisioner.new(user: @user, draft: @wizard.draft).call!
      assert_equal "school_owner", membership.role_assignments.first.role_key
      assert_equal "Riverdale Prep", membership.school.display_name
      assert @wizard.draft.reload.completed?
      assert_equal 0, SolutionEntitlement.count

      assert_no_difference -> { Organisation.count } do
        second = Provisioner.new(user: @user, draft: @wizard.draft).call!
        assert_equal membership.id, second.id
      end
    end

    test "records interests without commercial entitlements" do
      Provisioner.new(user: @user, draft: @wizard.draft).call!
      interests = @wizard.draft.reload.payload.dig("provisioned", "interests")
      assert_equal %w[finance timetable], interests
      assert_equal 0, SolutionEntitlement.count
    end

    test "multi_school provisioning grants organisation_owner at organisation scope" do
      user = create_user!(name: "Org Owner", phone: "+233241111113", phone_verified_at: Time.current)
      wizard = Wizard.new(user: user)
      wizard.continue_step!("school_details", { school_name: "Group School", organisation_name: "Group Org" })
      wizard.continue_step!("country_configuration", { country_code: "GH", timezone: "Africa/Accra" })
      wizard.continue_step!("institutional_structure", { structure: "multi_school" })
      wizard.continue_step!("main_campus", { campus_name: "Main" })
      wizard.continue_step!("solution_interests", { interests: [] })
      wizard.continue_step!("review", { confirmed: true })

      membership = Provisioner.new(user: user, draft: wizard.draft).call!
      assert_equal "organisation", membership.scope_type
      assert_nil membership.school_id
      assert_equal "organisation_owner", membership.role_assignments.first.role_key
      assert_equal "educational_organisation", membership.organisation.governance_mode
      assert_equal "Group School", membership.organisation.schools.first.display_name
    end

    test "rejects provisioning without confirmation" do
      user = create_user!(name: "Unconfirmed", phone: "+233241111112", phone_verified_at: Time.current)
      wizard = Wizard.new(user: user)
      wizard.continue_step!("school_details", { school_name: "No Confirm School" })
      wizard.continue_step!("country_configuration", { country_code: "GH", timezone: "Africa/Accra" })
      wizard.continue_step!("institutional_structure", { structure: "independent" })
      wizard.continue_step!("main_campus", { campus_name: "Main" })
      wizard.continue_step!("solution_interests", { interests: [] })
      wizard.save_step!("review", { confirmed: false })

      assert_raises(Provisioner::ProvisionError) do
        Provisioner.new(user: user, draft: wizard.draft).call!
      end
    end
  end
end
