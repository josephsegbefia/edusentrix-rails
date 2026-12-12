# frozen_string_literal: true

require "test_helper"

module Navigation
  class WorkspaceCatalogueTest < ActiveSupport::TestCase
    include PlatformFixtureHelper
    include Rails.application.routes.url_helpers

    setup do
      create_country!(code: "GH")
      @org = Organisation.create!(
        display_name: "Workspace Org",
        country_code: "GH",
        default_timezone: "Africa/Accra",
        governance_mode: "independent_school"
      )
      @school = School.create!(
        organisation: @org,
        display_name: "Workspace School",
        school_classification: "primary",
        country_code: "GH",
        timezone: "Africa/Accra"
      )
      @user = create_user!(name: "Workspace Owner", phone: "+233200009921", phone_verified_at: Time.current)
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
        def default_url_options = { host: "www.example.com" }
      end.new
    end

    test "resolves finance and timetable paths before core fallback" do
      assert_equal "finance", WorkspaceCatalogue.resolve_from_path("/workspace/finance").id
      assert_equal "finance", WorkspaceCatalogue.resolve_from_path("/workspace/finance/requests").id
      assert_equal "timetable", WorkspaceCatalogue.resolve_from_path("/workspace/timetable").id
      assert_equal "core", WorkspaceCatalogue.resolve_from_path("/workspace").id
      assert_equal "core", WorkspaceCatalogue.resolve_from_path("/workspace/solutions").id
    end

    test "core registry excludes operational solution entries" do
      SolutionEntitlement.create!(organisation: @org, school: @school, solution_key: "finance", status: "active", source: "test")
      registry = Registry.new(
        gate: @gate,
        helpers: @helpers,
        membership: @membership,
        organisation: @org,
        school: @school,
        request_path: "/workspace"
      )
      keys = registry.items.map(&:key)
      assert_includes keys, "solutions"
      assert_includes keys, "billing"
      refute_includes keys, "finance"
      refute_includes keys, "timetable"
      assert_equal "core", registry.workspace.id
    end

    test "finance path yields finance workspace navigation for entitled owners" do
      SolutionEntitlement.create!(organisation: @org, school: @school, solution_key: "finance", status: "active", source: "test")
      registry = Registry.new(
        gate: @gate,
        helpers: @helpers,
        membership: @membership,
        organisation: @org,
        school: @school,
        request_path: "/workspace/finance"
      )
      keys = registry.items.map(&:key)
      assert_equal "finance", registry.workspace.id
      assert_includes keys, "finance_overview"
      assert_includes keys, "finance_core"
      refute_includes keys, "students"
      refute_includes keys, "finance_inbox" # no book yet
    end

    test "switcher lists finance only when visible and keeps discovery routes" do
      availability = WorkspaceAvailability.new(
        actor: @user,
        membership: @membership,
        organisation: @org,
        school: @school,
        gate: @gate,
        helpers: @helpers
      )
      refute availability.accessible?(WorkspaceCatalogue::FINANCE)

      SolutionEntitlement.create!(organisation: @org, school: @school, solution_key: "finance", status: "active", source: "test")
      availability = WorkspaceAvailability.new(
        actor: @user,
        membership: @membership,
        organisation: @org,
        school: @school,
        gate: @gate,
        helpers: @helpers
      )
      assert availability.accessible?(WorkspaceCatalogue::FINANCE)
      groups = availability.switcher_entries.map(&:group)
      assert_includes groups, "core"
      assert_includes groups, "solutions"
      assert_includes groups, "discovery"
    end

    test "expired finance entitlement is not an operational workspace" do
      SolutionEntitlement.create!(
        organisation: @org,
        school: @school,
        solution_key: "finance",
        status: "expired",
        source: "test",
        ends_at: 1.day.ago
      )
      availability = WorkspaceAvailability.new(
        actor: @user,
        membership: @membership,
        organisation: @org,
        school: @school,
        gate: @gate,
        helpers: @helpers
      )
      refute availability.accessible?(WorkspaceCatalogue::FINANCE)
      registry = Registry.new(
        gate: @gate,
        helpers: @helpers,
        membership: @membership,
        organisation: @org,
        school: @school,
        request_path: "/workspace/finance"
      )
      assert_equal "core", registry.workspace.id
    end
  end
end
