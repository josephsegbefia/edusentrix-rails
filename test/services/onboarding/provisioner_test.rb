# frozen_string_literal: true

require "test_helper"

module Onboarding
  class ProvisionerTest < ActiveSupport::TestCase
    setup do
      create_country!(code: "GH")
      @user = create_user!(name: "Owner", phone: "+233241111111", phone_verified_at: Time.current)
      @wizard = Wizard.new(user: @user)
      @wizard.update_step!("school_details", { school_name: "Riverdale Prep", organisation_name: "Riverdale Org" })
      @wizard.update_step!("country_configuration", { country_code: "GH", timezone: "Africa/Accra" })
      @wizard.update_step!("institutional_structure", { structure: "independent" })
      @wizard.update_step!("main_campus", { campus_name: "Main", location_label: "Accra" })
      @wizard.update_step!("solution_interests", { interests: %w[finance timetable] })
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
  end
end
