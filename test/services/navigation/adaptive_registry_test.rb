# frozen_string_literal: true

require "test_helper"

module Navigation
  class AdaptiveRegistryTest < ActiveSupport::TestCase
    include PlatformFixtureHelper
    include Rails.application.routes.url_helpers

    setup do
      create_country!(code: "GH")
      @org = Organisation.create!(
        display_name: "Nav Org",
        country_code: "GH",
        default_timezone: "Africa/Accra",
        governance_mode: "independent_school"
      )
      @school = School.create!(
        organisation: @org,
        display_name: "Nav School",
        school_classification: "primary",
        country_code: "GH",
        timezone: "Africa/Accra"
      )
      Campus.create!(school: @school, display_name: "Main")
      @user = create_user!(name: "Nav Owner", phone: "+233200009911", phone_verified_at: Time.current)
      @membership = create_membership!(
        user: @user,
        organisation: @org,
        scope_type: "school",
        school: @school,
        roles: %w[school_owner]
      )
      @gate = Authorization::Gate.new(
        actor: @user,
        membership: @membership,
        organisation: @org,
        school: @school,
        campus: nil
      )
      @helpers = Class.new do
        include Rails.application.routes.url_helpers
        def default_url_options
          { host: "www.example.com" }
        end
      end.new
    end

    test "independent school registry exposes school profile instead of schools directory" do
      registry = Registry.new(
        gate: @gate,
        helpers: @helpers,
        membership: @membership,
        organisation: @org,
        school: @school
      )
      keys = registry.items.map(&:key)
      assert_includes keys, "school_profile"
      refute_includes keys, "schools"
      refute_includes keys, "organisation"
      refute_includes keys, "campuses"
    end

    test "educational org registry exposes organisation and schools for org scope" do
      @org.update!(governance_mode: "educational_organisation")
      org_user = create_user!(name: "Nav Org Owner", phone: "+233200009912", phone_verified_at: Time.current)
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
      registry = Registry.new(
        gate: gate,
        helpers: @helpers,
        membership: org_membership,
        organisation: @org,
        school: nil
      )
      keys = registry.items.map(&:key)
      assert_includes keys, "organisation"
      assert_includes keys, "schools"
      refute_includes keys, "school_profile"
    end
  end
end
